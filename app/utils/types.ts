import { locale } from './i18n'
export type Role = 'BA' | 'PM' | 'Frontend' | 'Backend' | 'DevOps' | 'QA' | 'Designer'
export type AppRole = 'student' | 'teacher' | 'admin'

export const ROLES: Role[] = ['BA', 'PM', 'Frontend', 'Backend', 'DevOps', 'QA', 'Designer']

export const ROLE_LABELS: Record<Role, string> = {
  BA: 'Бізнес-аналітик',
  PM: 'Проєктний менеджер',
  Frontend: 'Frontend',
  Backend: 'Backend',
  DevOps: 'DevOps',
  QA: 'QA',
  Designer: 'UI/UX дизайнер',
}

export const APP_ROLE_LABELS: Record<AppRole, string> = {
  student: 'Студент',
  teacher: 'Викладач',
  admin: 'Адмін',
}

export interface Profile {
  id: string
  email: string
  name: string
  team_role: Role
  app_role: AppRole
  course: number | null
  skills: string[]
  bio: string
  telegram: string | null
  avatar_url: string | null
  onboarded: boolean
  created_at: string
}

export interface Team {
  id: number
  assignment_id: number | null
  title: string
  description: string
  discipline: string
  stack: string[]
  open_roles: Role[]
  max_size: number | null
  deadline: string | null
  status: 'recruiting' | 'closed' | 'done'
  owner_id: string | null
  completed_at: string | null
  summary: string
  result_url: string | null
  updated_at: string
  created_at: string
}

export interface Member {
  team_id: number
  profile_id: string
  role: Role
  joined_at: string
}

export interface Application {
  id: number
  team_id: number
  profile_id: string
  role: Role
  message: string
  status: 'pending' | 'accepted' | 'rejected' | 'withdrawn'
  created_at: string
  decided_at: string | null
}

export interface Assignment {
  id: number
  teacher_id: string
  title: string
  description: string
  discipline: string
  group_name: string
  team_count: number
  team_size: number
  roles: Role[]
  deadline: string | null
  join_code: string
  created_at: string
}

export interface Task {
  id: number
  team_id: number
  title: string
  status: 'todo' | 'doing' | 'done'
  assignee_id: string | null
  position: number
  created_by: string | null
  created_at: string
  updated_at: string
}

export interface Message {
  id: number
  team_id: number
  author_id: string | null
  kind: 'text' | 'image' | 'video' | 'voice' | 'file' | 'call'
  body: string
  file_path: string | null
  file_name: string | null
  file_size: number | null
  created_at: string
}

export type ReportTarget = 'team' | 'profile' | 'message'
export type ReportReason = 'spam' | 'offensive' | 'fake' | 'other'
export const REPORT_REASONS: Record<ReportReason, string> = {
  spam: 'Спам або реклама',
  offensive: 'Образливий вміст',
  fake: 'Фейк або чужі дані',
  other: 'Інше',
}
export interface Report {
  id: number
  reporter_id: string | null
  target_type: ReportTarget
  target_id: string
  reason: ReportReason
  details: string
  status: 'open' | 'resolved' | 'dismissed'
  resolution: string
  created_at: string
}

export const fmtDate = (d?: string | null) =>
  d ? new Date(d).toLocaleDateString(locale(), { day: 'numeric', month: 'long', year: 'numeric' }) : '—'

export const fmtTime = (d: string) =>
  new Date(d).toLocaleTimeString(locale(), { hour: '2-digit', minute: '2-digit' })

export const fmtSize = (b?: number | null) =>
  !b ? '' : b < 1024 * 1024 ? `${Math.round(b / 1024)} КБ` : `${(b / 1024 / 1024).toFixed(1)} МБ`

/** Turns Postgres / Supabase errors into short Ukrainian messages. */
export function humanError(e: unknown): string {
  const msg = (e as { message?: string })?.message ?? String(e)
  const map: [RegExp, string][] = [
    [/only @ukd\.edu\.ua/i, 'Lanka доступна лише для пошти @ukd.edu.ua.'],
    [/team is full/i, 'Команда вже повна.'],
    [/role is not open/i, 'Ця роль уже зайнята.'],
    [/already in a team/i, 'Ти вже в команді цього завдання.'],
    [/join the assignment first/i, 'Спершу приєднайся до завдання за кодом.'],
    [/code not found/i, 'Такого коду немає. Перевір його у викладача.'],
    [/teachers only/i, 'Це може лише викладач.'],
    [/not allowed|row-level security|only the captain/i, 'Недостатньо прав для цієї дії.'],
    [/invites_one_pending/i, 'Запрошення цій людині вже надіслано.'],
    [/duplicate key|applications_one_active/i, 'Ти вже подав заявку на цю роль.'],
    [/blocked in Lanka/i, 'Цей акаунт заблоковано в Lanka. Звернись до адміністратора.'],
    [/reports_one_open_per_reporter/i, 'Ти вже поскаржився на це. Адміністратор розгляне.'],
    [/result_url_check|teams_result_url/i, 'Посилання має починатися з http:// або https://'],
    [/already a member/i, 'Ця людина вже в команді.'],
    [/invitee is not in this assignment/i, 'Ця людина не приєдналась до завдання.'],
    [/recruiting is closed/i, 'Набір у команду закрито.'],
    [/check constraint/i, 'Перевір поля: щось задовге або порожнє.'],
    [/Failed to fetch|NetworkError/i, 'Немає зв’язку з сервером. Перевір інтернет.'],
  ]
  for (const [re, text] of map) if (re.test(msg)) return text
  return msg
}
