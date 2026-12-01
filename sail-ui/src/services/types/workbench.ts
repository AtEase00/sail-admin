import type { Identifier, LongValue } from './sail'

/** 工作台真实统计与会话摘要，字段与后端只读视图保持一致。 */
export interface AuditDay {
  date: string
  success: LongValue
  failed: LongValue
  loginFailures: LongValue
}
export interface AuditOverview {
  from: string
  to: string
  days: AuditDay[]
  actions: { action: string, count: LongValue }[]
  recent: { id: Identifier, userId: Identifier | null, username: string | null, nickname: string | null, action: string, success: boolean, createdAt: string }[]
}
export interface OnlineOverview {
  total: LongValue
  sessionTotal: LongValue
  records: { id: Identifier, username: string, nickname: string, sessions: LongValue, latestLoginAt: string }[]
}
