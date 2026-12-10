export type Role = 'BA' | 'PM' | 'Frontend' | 'Backend' | 'DevOps' | 'QA' | 'Designer'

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

export interface Profile {
  id: string
  name: string
  role: Role
  course: number
  skills: string[]
  bio: string
}

export interface Member {
  profileId: string
  name: string
  role: Role
  course: number
}

export interface Team {
  id: number
  title: string
  description: string
  discipline: string
  stack: string[]
  members: Member[]
  openRoles: Role[]
  deadline: string
  createdAt: string
  ownerId: string | null
}

export interface Application {
  id: number
  teamId: number
  profileId: string
  role: Role
  message: string
  status: 'pending' | 'accepted' | 'rejected'
  date: string
}
