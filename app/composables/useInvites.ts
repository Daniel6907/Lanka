import type { Role } from '~/utils/types'

export interface Invite { id: number, team_id: number, profile_id: string, role: Role, invited_by: string | null, status: 'pending' | 'accepted' | 'declined' | 'cancelled', created_at: string }

/** Invites visible to me (sent to me, or for teams I manage), kept fresh via realtime. */
export function useInvites() {
  const sb = useSupabase()
  const lanka = useLanka()
  const list = ref<Invite[]>([])
  const error = ref('')
  const load = async () => {
    const { data, error: e } = await sb.from('invites').select('*').order('created_at', { ascending: false })
    if (e) error.value = humanError(e); else list.value = (data ?? []) as Invite[]
  }
  let ch: ReturnType<typeof sb.channel> | null = null
  onMounted(() => {
    load()
    ch = sb.channel(`invites-${Math.random().toString(36).slice(2)}`)
      .on('postgres_changes', { event: '*', schema: 'public', table: 'invites' }, load).subscribe()
  })
  onBeforeUnmount(() => { if (ch) sb.removeChannel(ch) })

  const call = async (fn: string, args: Record<string, unknown>) => {
    error.value = ''
    const { error: e } = await sb.rpc(fn, args)
    if (e) error.value = humanError(e)
    await Promise.all([load(), lanka.reload()])
  }
  return {
    list, error, load,
    respond: (id: number, accept: boolean) => call('respond_invite', { inv: id, accept }),
    cancel: (id: number) => call('cancel_invite', { inv: id }),
  }
}
