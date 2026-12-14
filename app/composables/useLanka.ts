import type { Application, Member, Profile, Role, Team } from '~/utils/types'

/** Shared, realtime-synced view of everything the signed-in user may see (RLS decides what). */
interface LankaState {
  ready: boolean
  error: string
  profiles: Profile[]
  teams: Team[]
  members: Member[]
  applications: Application[]
}

let channelStarted = false
let timer: ReturnType<typeof setTimeout> | null = null

export function useLanka() {
  const state = useState<LankaState>('lanka', () => ({
    ready: false, error: '', profiles: [], teams: [], members: [], applications: [],
  }))
  const sb = useSupabase()
  const { state: auth } = useAuth()

  const load = async () => {
    const [p, t, m, a] = await Promise.all([
      sb.from('profiles').select('*').order('name'),
      sb.from('teams').select('*').order('created_at', { ascending: false }),
      sb.from('members').select('*').order('joined_at'),
      sb.from('applications').select('*').order('created_at', { ascending: false }),
    ])
    const err = p.error || t.error || m.error || a.error
    if (err) { state.value.error = humanError(err); state.value.ready = true; return }
    Object.assign(state.value, {
      profiles: p.data ?? [], teams: t.data ?? [], members: m.data ?? [], applications: a.data ?? [],
      error: '', ready: true,
    })
  }
  const reload = () => { if (timer) clearTimeout(timer); timer = setTimeout(load, 200) }

  const start = () => {
    if (!import.meta.client || channelStarted) return
    channelStarted = true
    load()
    const ch = sb.channel('lanka-global')
    for (const table of ['profiles', 'teams', 'members', 'applications']) {
      ch.on('postgres_changes', { event: '*', schema: 'public', table }, reload)
    }
    ch.subscribe()
  }

  const meId = computed(() => auth.value.me?.id ?? null)
  const profileOf = (id?: string | null) => state.value.profiles.find(p => p.id === id)
  const getTeam = (id: number) => state.value.teams.find(t => t.id === id)
  const membersOf = (teamId: number) => state.value.members.filter(m => m.team_id === teamId)
  const isMember = (teamId: number) => state.value.members.some(m => m.team_id === teamId && m.profile_id === meId.value)
  const isCaptain = (team: Team) => !!meId.value && team.owner_id === meId.value
  const myApplication = (teamId: number, role: Role) =>
    state.value.applications.find(a => a.team_id === teamId && a.role === role && a.profile_id === meId.value && ['pending', 'accepted'].includes(a.status))
  const pendingFor = (teamId: number) => state.value.applications.filter(a => a.team_id === teamId && a.status === 'pending')
  const myTeams = computed(() => state.value.teams.filter(t => isMember(t.id)))

  const run = async (p: PromiseLike<{ error: unknown }>) => {
    const { error } = await p
    if (error) throw new Error(humanError(error))
    await load()
  }

  const createTeam = async (d: { title: string, description: string, discipline: string, stack: string[], openRoles: Role[], deadline: string | null, myRole: Role }) => {
    const { data, error } = await sb.rpc('create_team', {
      p_title: d.title, p_description: d.description, p_discipline: d.discipline, p_stack: d.stack,
      p_open_roles: d.openRoles, p_deadline: d.deadline, p_my_role: d.myRole,
    })
    if (error) throw new Error(humanError(error))
    await load()
    return data as number
  }

  return {
    state, start, reload: load, meId, profileOf, getTeam, membersOf, isMember, isCaptain, myApplication, pendingFor, myTeams,
    createTeam,
    updateTeam: (id: number, patch: Partial<Team>) => run(sb.from('teams').update(patch).eq('id', id)),
    deleteTeam: (id: number) => run(sb.from('teams').delete().eq('id', id)),
    apply: (teamId: number, role: Role, message: string) =>
      run(sb.from('applications').insert({ team_id: teamId, profile_id: meId.value, role, message })),
    decide: (appId: number, accept: boolean) => run(sb.rpc('decide_application', { app_id: appId, accept })),
    withdraw: (appId: number) => run(sb.rpc('withdraw_application', { app_id: appId })),
    leave: (teamId: number) => run(sb.rpc('leave_team', { t: teamId })),
    removeMember: (teamId: number, p: string) => run(sb.rpc('remove_member', { t: teamId, p })),
    transferCaptain: (teamId: number, p: string) => run(sb.rpc('transfer_captain', { t: teamId, p })),
    joinTeamRole: (teamId: number, r: Role) => run(sb.rpc('join_team_role', { t: teamId, r })),
  }
}
