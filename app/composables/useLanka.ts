import { createClient, type SupabaseClient } from '@supabase/supabase-js'
import type { Application, Member, Profile, Role, Team } from '~/data/mock'

const ME_KEY = 'lanka-me'

const localDate = (iso: string) => {
  const d = new Date(iso)
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`
}

let client: SupabaseClient | null = null
let channelStarted = false
let reloadTimer: ReturnType<typeof setTimeout> | null = null

function sb() {
  if (!client) {
    const cfg = useRuntimeConfig().public
    client = createClient(cfg.supabaseUrl as string, cfg.supabaseKey as string)
  }
  return client
}

interface LankaState {
  ready: boolean
  error: string
  profiles: Profile[]
  teams: Team[]
  applications: Application[]
  meId: string | null
}

export function useLanka() {
  const state = useState<LankaState>('lanka', () => ({
    ready: false, error: '', profiles: [], teams: [], applications: [], meId: null,
  }))

  const load = async () => {
    const db = sb()
    const [p, t, m, a] = await Promise.all([
      db.from('profiles').select('*'),
      db.from('teams').select('*').order('created_at', { ascending: false }),
      db.from('members').select('*').order('joined_at'),
      db.from('applications').select('*').order('created_at', { ascending: false }),
    ])
    const err = p.error || t.error || m.error || a.error
    if (err) { state.value.error = err.message; state.value.ready = true; return }

    const profiles: Profile[] = (p.data ?? []).map(r => ({
      id: r.id, name: r.name, role: r.role, course: r.course, skills: r.skills ?? [], bio: r.bio ?? '',
    }))
    const byId = new Map(profiles.map(x => [x.id, x]))
    const teams: Team[] = (t.data ?? []).map(r => ({
      id: r.id,
      title: r.title,
      description: r.description,
      discipline: r.discipline,
      stack: r.stack ?? [],
      openRoles: r.open_roles ?? [],
      deadline: r.deadline ?? '',
      createdAt: r.created_at ? localDate(r.created_at) : '',
      ownerId: r.owner_id,
      members: (m.data ?? []).filter(x => x.team_id === r.id).map((x): Member => {
        const pr = byId.get(x.profile_id)
        return { profileId: x.profile_id, name: pr?.name ?? '—', role: x.role, course: pr?.course ?? 0 }
      }),
    }))
    const applications: Application[] = (a.data ?? []).map(r => ({
      id: r.id, teamId: r.team_id, profileId: r.profile_id, role: r.role,
      message: r.message ?? '', status: r.status, date: r.created_at ? localDate(r.created_at) : '',
    }))

    if (state.value.meId && !byId.has(state.value.meId)) {
      state.value.meId = null
      try { localStorage.removeItem(ME_KEY) } catch { /* ignore */ }
    }
    Object.assign(state.value, { profiles, teams, applications, error: '', ready: true })
  }

  const scheduleReload = () => {
    if (reloadTimer) clearTimeout(reloadTimer)
    reloadTimer = setTimeout(load, 150)
  }

  if (import.meta.client && !channelStarted) {
    channelStarted = true
    try { state.value.meId = localStorage.getItem(ME_KEY) } catch { /* ignore */ }
    load()
    const ch = sb().channel('lanka-live')
    for (const table of ['profiles', 'teams', 'members', 'applications']) {
      ch.on('postgres_changes', { event: '*', schema: 'public', table }, scheduleReload)
    }
    ch.subscribe()
  }

  const me = computed(() => state.value.profiles.find(p => p.id === state.value.meId) ?? null)
  const profileOf = (id: string) => state.value.profiles.find(p => p.id === id)
  const getTeam = (id: number) => state.value.teams.find(t => t.id === id)
  const isMember = (team: Team) => !!state.value.meId && team.members.some(m => m.profileId === state.value.meId)
  const isOwner = (team: Team) => !!state.value.meId && team.ownerId === state.value.meId
  const myApplication = (teamId: number, role: Role) =>
    state.value.applications.find(a => a.teamId === teamId && a.role === role && a.profileId === state.value.meId)
  const incomingFor = (teamId: number) =>
    state.value.applications.filter(a => a.teamId === teamId && a.status === 'pending')

  const fail = (e: { message: string } | null) => { if (e) throw new Error(e.message) }

  const register = async (data: Omit<Profile, 'id'>) => {
    const { data: row, error } = await sb().from('profiles').insert(data).select().single()
    fail(error)
    state.value.meId = row.id
    try { localStorage.setItem(ME_KEY, row.id) } catch { /* ignore */ }
    await load()
  }

  const loginAs = (id: string) => {
    state.value.meId = id
    try { localStorage.setItem(ME_KEY, id) } catch { /* ignore */ }
  }

  const logout = () => {
    state.value.meId = null
    try { localStorage.removeItem(ME_KEY) } catch { /* ignore */ }
  }

  const apply = async (teamId: number, role: Role, message: string) => {
    if (!state.value.meId || myApplication(teamId, role)) return
    const { error } = await sb().from('applications').insert({
      team_id: teamId, profile_id: state.value.meId, role, message,
    })
    fail(error)
    await load()
  }

  const decide = async (appId: number, accept: boolean) => {
    const { error } = await sb().rpc('decide_application', { app_id: appId, accept })
    fail(error)
    await load()
  }

  const createTeam = async (data: { title: string, description: string, discipline: string, stack: string[], openRoles: Role[], deadline: string }) => {
    const m = me.value
    if (!m) throw new Error('Спершу увійди')
    const { data: row, error } = await sb().from('teams').insert({
      title: data.title, description: data.description, discipline: data.discipline,
      stack: data.stack, open_roles: data.openRoles, deadline: data.deadline, owner_id: m.id,
    }).select().single()
    fail(error)
    const r2 = await sb().from('members').insert({ team_id: row.id, profile_id: m.id, role: m.role })
    fail(r2.error)
    await load()
    return row.id as number
  }

  return {
    state, me, profileOf, getTeam, isMember, isOwner, myApplication, incomingFor,
    register, loginAs, logout, apply, decide, createTeam, reload: load,
  }
}
