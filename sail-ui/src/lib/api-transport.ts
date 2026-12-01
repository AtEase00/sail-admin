import type { FetchContext } from 'ofetch'

import { ofetch } from 'ofetch'
import { ref } from 'vue'

import type { ApiResult } from '@/services/types/sail'

import { API_BASE_URL, API_TIMEOUT } from '@/constants/app-config'

/** 公开协商结果只含公钥，AES 会话密钥仅保留到本次响应解密。 */
export interface TransportConfig { enabled: boolean, ready: boolean, publicKey: string, algorithm: string, windowSeconds: number, serverTime: string, demo: boolean }
interface EncryptionContext { key: CryptoKey, method: string, path: string, nonce: string }
const requests = new WeakMap<object, EncryptionContext>()
let pending: Promise<TransportConfig> | undefined
export const demoEnvironment = ref(false)

/** 合并并发协商但不跨请求缓存策略，管理员保存后下一请求立即使用新配置。 */
export async function transportConfig(): Promise<TransportConfig> {
  if (pending)
    return pending
  pending = ofetch<ApiResult<TransportConfig>>('/system/auth/transport', { baseURL: API_BASE_URL, timeout: API_TIMEOUT, retry: 0, cache: 'no-store' })
    .then((result) => {
      if (result.code !== 0)
        throw new Error(result.message)
      demoEnvironment.value = result.data.demo
      return result.data
    })
    .finally(() => { pending = undefined })
  return pending
}
/** 二进制与 Base64 相互转换，不把密钥材料写入浏览器持久存储。 */
function encode(value: ArrayBuffer | Uint8Array<ArrayBuffer>) {
  let binary = ''
  for (const byte of new Uint8Array(value))
    binary += String.fromCharCode(byte)
  return btoa(binary)
}
function decode(value: string) {
  return Uint8Array.from(atob(value), char => char.charCodeAt(0))
}
/** 与服务端精确路由白名单保持一致，文件流保留现有协议。 */
function stream(path: string, method: string) {
  return method === 'POST'
    ? ['/api/file/objects', '/api/file/website-logo'].includes(path)
    : method === 'GET' && (/^\/api\/file\/(?:public\/\d+|objects\/\d+\/download)$/.test(path) || /^\/api\/messages\/tasks\/\d+\/(?:attachments\/\d+|receipts\/export)$/.test(path))
}
/** 统一入口加密 JSON 正文和查询参数；AAD 绑定 HTTP 方法与真实 API 路径。 */
export async function encryptRequest(context: FetchContext) {
  if (typeof context.request !== 'string')
    throw new Error('接口请求必须使用明确的路径')
  const method = (context.options.method ?? 'GET').toUpperCase()
  const url = new URL(`${API_BASE_URL.replace(/\/$/, '')}/${context.request.replace(/^\//, '')}`, window.location.origin)
  const path = url.pathname
  if (path === '/api/system/auth/transport')
    return
  const config = await transportConfig()
  if (config.demo && method !== 'GET' && !(method === 'POST' && ['/api/system/auth/login', '/api/system/auth/logout', '/api/system/auth/totp/verify'].includes(path)))
    throw new Error('演示环境仅允许查看，禁止修改操作')
  if (stream(path, method) || !config.enabled)
    return
  if (!globalThis.crypto?.subtle)
    throw new Error('接口加密需要 HTTPS 或本机安全环境')
  // 每次请求生成新的 AES 密钥和随机数，RSA 只用于封装该密钥。
  const key = await crypto.subtle.generateKey({ name: 'AES-GCM', length: 256 }, true, ['encrypt', 'decrypt'])
  const publicKey = await crypto.subtle.importKey('spki', decode(config.publicKey), { name: 'RSA-OAEP', hash: 'SHA-256' }, false, ['encrypt'])
  const wrapped = await crypto.subtle.encrypt({ name: 'RSA-OAEP' }, publicKey, await crypto.subtle.exportKey('raw', key))
  const iv = crypto.getRandomValues(new Uint8Array(12))
  const nonce = crypto.randomUUID()
  const body = typeof context.options.body === 'string' ? JSON.parse(context.options.body) : context.options.body ?? null
  const query = { ...Object.fromEntries(url.searchParams), ...context.options.params, ...context.options.query }
  const payload = new TextEncoder().encode(JSON.stringify({ ts: config.serverTime, nonce, query, body }))
  const data = await crypto.subtle.encrypt({ name: 'AES-GCM', iv, additionalData: new TextEncoder().encode(`sail:v1:req:${method}:${path}`) }, key, payload)
  const envelope = { key: encode(wrapped), iv: encode(iv), data: encode(data) }
  context.options.headers = new Headers(context.options.headers)
  context.options.headers.set('X-Sail-Encrypted', '1')
  context.options.query = method === 'GET' ? { __sail: JSON.stringify(envelope) } : undefined
  context.options.params = undefined
  context.request = context.request.split('?')[0]!
  context.options.body = method === 'GET' ? undefined : envelope
  requests.set(context.options, { key, method, path, nonce })
}
/** 先解密再交给统一响应和会话失效处理；成功响应不允许静默降级成明文。 */
export async function decryptResponse(context: FetchContext) {
  const state = requests.get(context.options)
  if (!state || !context.response)
    return
  requests.delete(context.options)
  if (context.response.headers.get('X-Sail-Encrypted') !== '1') {
    if (context.response.ok)
      throw new Error('服务端未返回加密响应')
    return
  }
  const envelope = context.response._data as { iv: string, data: string }
  const additionalData = new TextEncoder().encode(`sail:v1:res:${state.method}:${state.path}:${state.nonce}:${context.response.status}`)
  const raw = await crypto.subtle.decrypt({ name: 'AES-GCM', iv: decode(envelope.iv), additionalData }, state.key, decode(envelope.data))
  context.response._data = JSON.parse(new TextDecoder().decode(raw))
}
