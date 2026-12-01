/** Sail 后端真实响应与跨页面共享资料。 */
export interface ApiResult<T> {
  code: number
  message: string
  data: T
  traceId: string
}
/** 后端 Java Long 与 long 统一以十进制字符串传输，前端不得转成 number。 */
export type LongValue = string
/** 主键和关联编号沿用后端 Long 的字符串传输契约。 */
export type Identifier = LongValue
export interface PageResult<T> {
  total: LongValue
  page: LongValue
  size: LongValue
  records: T[]
}
export interface UserInfo {
  id: Identifier
  username: string
  nickname: string
  deptId: Identifier | null
  status: number
}
export interface ProfileInfo {
  user: UserInfo
  department: string | null
  createdAt: string | null
}
export interface MenuInfo {
  id: Identifier
  parentId: Identifier | null
  name: string
  path: string | null
  permission: string | null
  type: string
  icon: string | null
  status: number
}
export interface Identity {
  user: UserInfo
  roles: string[]
  permissions: string[]
}
export interface LoginRequest {
  totpCode?: string
  username: string
  password: string
}
export interface LoginResult {
  requiresTotpEnrollment: false
  tokenName: string
  tokenValue: string
  timeout: LongValue
}
export interface LoginEnrollmentResult {
  requiresTotpEnrollment: true
  enrollmentToken: string
  secret: string
  otpauthUri: string
}
export type LoginOutcome = LoginResult | LoginEnrollmentResult
export type Row = Record<string, unknown> & { id: Identifier }
export interface MessageRecord extends Row {
  title: string
  content: string
  readFlag: boolean
  createdAt: string
  senderId: Identifier | null
}
export interface StorageInfo extends Row {
  name: string
  type: string
  endpoint: string | null
  bucket: string | null
  region: string | null
  enabled: boolean
  selected: boolean
  credentialsConfigured: boolean
}
