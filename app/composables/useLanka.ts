import { TEAMS, type Application, type Role, type Team } from '~/data/mock'

const STORAGE_KEY = 'lanka-demo-v2'

interface Profile {
  name: string
  course: number
  role: Role
  skills: string[]
  bio: string
}

interface LankaState {
  teams: Team[]
  applications: Application[]
  profile: Profile
}

const defaults = (): LankaState => ({
  teams: structuredClone(TEAMS),
  applications: [],
  profile: {
    name: 'Даніїл К.',
    course: 3,
    role: 'PM',
    skills: ['Scrum', 'Jira', 'React', 'NestJS', 'PostgreSQL'],
    bio: 'Організовую команду, веду бэклог і стежу, щоб проєкт дійшов до релізу.',
  },
})

export function useLanka() {
  const state = useState<LankaState>('lanka', defaults)
  const loaded = useState('lanka-loaded', () => false)

  if (import.meta.client && !loaded.value) {
    loaded.value = true
    try {
      const raw = localStorage.getItem(STORAGE_KEY)
      if (raw) state.value = { ...defaults(), ...JSON.parse(raw) }
    } catch { /* storage unavailable — demo works in memory */ }
    watch(state, (v) => {
      try { localStorage.setItem(STORAGE_KEY, JSON.stringify(v)) } catch { /* ignore */ }
    }, { deep: true })
  }

  const getTeam = (id: number) => state.value.teams.find(t => t.id === id)

  const hasApplied = (teamId: number, role: Role) =>
    state.value.applications.some(a => a.teamId === teamId && a.role === role)

  const apply = (teamId: number, role: Role, message: string) => {
    if (hasApplied(teamId, role)) return
    state.value.applications.unshift({
      teamId, role, message,
      status: 'pending',
      date: new Date().toISOString().slice(0, 10),
    })
  }

  const createTeam = (data: Omit<Team, 'id' | 'createdAt' | 'members'>) => {
    const id = Math.max(0, ...state.value.teams.map(t => t.id)) + 1
    const p = state.value.profile
    state.value.teams.unshift({
      ...data,
      id,
      createdAt: new Date().toISOString().slice(0, 10),
      members: [{ name: p.name, role: p.role, course: p.course }],
    })
    return id
  }

  const reset = () => { state.value = defaults() }

  return { state, getTeam, hasApplied, apply, createTeam, reset }
}
