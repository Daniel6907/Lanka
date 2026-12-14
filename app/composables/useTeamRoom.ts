import type { RealtimeChannel } from '@supabase/supabase-js'

export interface PresenceUser { id: string, name: string, avatar: string | null, editing: string | null }

/** One realtime channel per open team page: presence (who is here / editing what) + row changes. */
export function useTeamRoom(teamId: number) {
  const sb = useSupabase()
  const { state: auth } = useAuth()
  const people = ref<PresenceUser[]>([])
  const listeners = new Map<string, Set<() => void>>()
  let ch: RealtimeChannel | null = null
  let editing: string | null = null

  const emit = (table: string) => listeners.get(table)?.forEach(fn => fn())
  const onChange = (table: string, fn: () => void) => {
    if (!listeners.has(table)) listeners.set(table, new Set())
    listeners.get(table)!.add(fn)
  }

  const track = () => {
    const me = auth.value.me
    if (!ch || !me) return
    ch.track({ id: me.id, name: me.name, avatar: me.avatar_url, editing } satisfies PresenceUser)
  }
  const setEditing = (field: string | null) => { editing = field; track() }

  onMounted(() => {
    ch = sb.channel(`team-${teamId}`, { config: { presence: { key: auth.value.me?.id ?? 'anon' } } })
    for (const table of ['team_tasks', 'messages', 'members', 'applications']) {
      ch.on('postgres_changes', { event: '*', schema: 'public', table, filter: `team_id=eq.${teamId}` }, () => emit(table))
    }
    ch.on('postgres_changes', { event: '*', schema: 'public', table: 'teams', filter: `id=eq.${teamId}` }, () => emit('teams'))
    ch.on('presence', { event: 'sync' }, () => {
      const st = ch!.presenceState<PresenceUser>()
      const seen = new Map<string, PresenceUser>()
      Object.values(st).flat().forEach(p => seen.set(p.id, p))
      people.value = [...seen.values()]
    })
    ch.subscribe((s) => { if (s === 'SUBSCRIBED') track() })
  })
  onBeforeUnmount(() => { if (ch) sb.removeChannel(ch) })

  return { people, setEditing, onChange }
}
