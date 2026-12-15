<script setup lang="ts">
interface Notification { id: number, kind: string, title: string, body: string, link: string | null, read_at: string | null, created_at: string }

const sb = useSupabase()
const { state: auth } = useAuth()
const items = ref<Notification[]>([])
const open = ref(false)
const root = ref<HTMLElement | null>(null)
const unread = computed(() => items.value.filter(n => !n.read_at).length)

const load = async () => {
  const { data } = await sb.from('notifications').select('*').order('created_at', { ascending: false }).limit(30)
  items.value = (data ?? []) as Notification[]
}
let ch: ReturnType<typeof sb.channel> | null = null
onMounted(() => {
  load()
  ch = sb.channel('my-notifications')
    .on('postgres_changes', { event: '*', schema: 'public', table: 'notifications', filter: `profile_id=eq.${auth.value.me?.id}` }, (p) => {
      load()
      if (p.eventType === 'INSERT' && document.hidden && 'Notification' in window && Notification.permission === 'granted') {
        const n = p.new as Notification
        new Notification(n.title, { body: n.body })
      }
    })
    .subscribe()
  document.addEventListener('click', outside)
})
onBeforeUnmount(() => { if (ch) sb.removeChannel(ch); document.removeEventListener('click', outside) })
const outside = (e: MouseEvent) => { if (open.value && root.value && !root.value.contains(e.target as Node)) open.value = false }

const toggle = async () => {
  open.value = !open.value
  if (open.value && 'Notification' in window && Notification.permission === 'default') Notification.requestPermission()
  if (open.value && unread.value) { await sb.rpc('mark_notifications_read'); }
}
const go = (n: Notification) => { open.value = false; if (n.link) navigateTo(n.link) }
const ago = (d: string) => {
  const m = Math.round((Date.now() - new Date(d).getTime()) / 60000)
  return m < 1 ? 'щойно' : m < 60 ? `${m} хв` : m < 1440 ? `${Math.round(m / 60)} год` : fmtDate(d)
}
const clearAll = async () => { await sb.from('notifications').delete().eq('profile_id', auth.value.me!.id); await load() }
</script>

<template>
  <div ref="root" class="bell-wrap">
    <button class="bell" :aria-label="unread ? `Сповіщення: ${unread} нових` : 'Сповіщення'" :aria-expanded="open" @click.stop="toggle">
      🔔<span v-if="unread" class="dot">{{ unread > 9 ? '9+' : unread }}</span>
    </button>
    <div v-if="open" class="panel" role="dialog" aria-label="Сповіщення">
      <div class="ph"><b>Сповіщення</b><button v-if="items.length" class="linkish" @click="clearAll">Очистити</button></div>
      <p v-if="!items.length" class="muted empty">Поки тихо.</p>
      <button v-for="n in items" :key="n.id" class="item" :class="{ new: !n.read_at }" @click="go(n)">
        <span class="t"><span translate="no">{{ n.title }}</span></span>
        <span v-if="n.body" class="b muted"><span translate="no">{{ n.body }}</span></span>
        <span class="d muted">{{ ago(n.created_at) }}</span>
      </button>
    </div>
  </div>
</template>

<style scoped>
.bell-wrap { position: relative; }
.bell { background: none; border: none; font-size: 18px; cursor: pointer; position: relative; padding: 4px; }
.dot { position: absolute; top: -2px; right: -6px; background: var(--red); color: #fff; font-size: 10px; font-weight: 700; border-radius: 999px; padding: 1px 5px; }
.panel { position: absolute; right: 0; top: 36px; width: 340px; max-height: 440px; overflow-y: auto; background: #fff; border: 1px solid var(--line); border-radius: 12px; box-shadow: 0 12px 32px rgba(0, 0, 0, .12); z-index: 40; }
.ph { display: flex; justify-content: space-between; align-items: center; padding: 12px 14px; border-bottom: 1px solid var(--line); }
.empty { padding: 20px; text-align: center; margin: 0; }
.item { display: flex; flex-direction: column; gap: 2px; width: 100%; text-align: left; background: none; border: none; border-bottom: 1px solid var(--line); padding: 10px 14px; cursor: pointer; font: inherit; }
.item:hover { background: #fafafa; }
.item.new { background: #fff7f7; }
.t { font-weight: 600; font-size: 14px; }
.b, .d { font-size: 12px; }
.linkish { background: none; border: none; color: var(--muted); font: inherit; font-size: 13px; cursor: pointer; text-decoration: underline; }
@media (max-width: 860px) { .panel { position: fixed; left: 12px; right: 12px; top: 64px; width: auto; } }
</style>
