<script setup lang="ts">
import type { Message, Report } from '~/utils/types'

const sb = useSupabase()
const lanka = useLanka()
const { profileOf, getTeam } = lanka
const reports = ref<Report[]>([])
const msgs = ref<Record<string, Message>>({})
const banned = ref<{ email: string, reason: string, created_at: string }[]>([])
const showClosed = ref(false)
const error = ref('')
const busy = ref(false)

const load = async () => {
  const [r, b] = await Promise.all([
    sb.from('reports').select('*').order('created_at', { ascending: false }).limit(200),
    sb.from('banned_emails').select('*').order('created_at', { ascending: false }),
  ])
  if (r.error) { error.value = humanError(r.error); return }
  reports.value = r.data as Report[]
  banned.value = b.data ?? []
  const ids = reports.value.filter(x => x.target_type === 'message').map(x => Number(x.target_id))
  if (ids.length) {
    const { data } = await sb.from('messages').select('*').in('id', ids)
    msgs.value = Object.fromEntries((data ?? []).map(m => [String(m.id), m as Message]))
  }
}
let ch: ReturnType<typeof sb.channel> | null = null
onMounted(() => { load(); ch = sb.channel('admin-reports').on('postgres_changes', { event: '*', schema: 'public', table: 'reports' }, load).subscribe() })
onBeforeUnmount(() => { if (ch) sb.removeChannel(ch) })

const list = computed(() => reports.value.filter(r => showClosed.value || r.status === 'open'))
const openCount = computed(() => reports.value.filter(r => r.status === 'open').length)
const statusLabel = { open: 'Відкрита', resolved: 'Вирішено', dismissed: 'Відхилено' } as const

const run = async (fn: () => PromiseLike<{ error: unknown }>, then?: () => PromiseLike<{ error: unknown }>) => {
  busy.value = true; error.value = ''
  const { error: e } = await fn()
  if (e) error.value = humanError(e)
  else if (then) { const { error: e2 } = await then(); if (e2) error.value = humanError(e2) }
  busy.value = false
  await Promise.all([load(), lanka.reload()])
}
const resolve = (r: Report, s: 'resolved' | 'dismissed', note = '') => run(() => sb.rpc('resolve_report', { r: r.id, s, note }))
const deleteTeam = (r: Report) => {
  if (!confirm('Видалити команду разом із задачами й чатом?')) return
  run(() => sb.from('teams').delete().eq('id', Number(r.target_id)), () => sb.rpc('resolve_report', { r: r.id, s: 'resolved', note: 'Команду видалено' }))
}
const deleteMessage = (r: Report) =>
  run(() => sb.from('messages').delete().eq('id', Number(r.target_id)), () => sb.rpc('resolve_report', { r: r.id, s: 'resolved', note: 'Повідомлення видалено' }))
const ban = (r: Report) => {
  const name = profileOf(r.target_id)?.name ?? 'користувача'
  const why = prompt(`Заблокувати ${name}? Акаунт і всі його дані буде видалено, повторно зареєструватися з цією поштою не вийде.\n\nПричина:`, 'Порушення правил')
  if (why === null) return
  run(() => sb.rpc('ban_user', { p: r.target_id, why }))
}
const unban = (email: string) => { if (confirm(`Розблокувати ${email}?`)) run(() => sb.rpc('unban_email', { e: email })) }
</script>

<template>
  <div id="reports" class="card">
    <div class="head">
      <h2>Скарги <span v-if="openCount" class="chip chip-role">{{ openCount }} відкритих</span></h2>
      <label class="check"><input v-model="showClosed" type="checkbox"> Показати закриті</label>
    </div>
    <p v-if="error" class="err" role="alert">{{ error }}</p>
    <p v-if="!list.length" class="muted">Скарг немає.</p>
    <div v-for="r in list" :key="r.id" class="rep">
      <div class="grow">
        <div class="muted small">{{ fmtDate(r.created_at) }} · від {{ profileOf(r.reporter_id)?.name ?? 'видаленого користувача' }} · <span :class="r.status">{{ statusLabel[r.status] }}</span></div>
        <b>{{ REPORT_REASONS[r.reason] }}</b><span v-if="r.details"> — <span translate="no">{{ r.details }}</span></span>
        <div class="target">
          <template v-if="r.target_type === 'team'">Команда: <NuxtLink :to="`/teams/${r.target_id}`">{{ getTeam(Number(r.target_id))?.title ?? `#${r.target_id} (видалена)` }}</NuxtLink></template>
          <template v-else-if="r.target_type === 'profile'">Профіль: <NuxtLink :to="`/u/${r.target_id}`">{{ profileOf(r.target_id)?.name ?? 'видалений' }}</NuxtLink></template>
          <template v-else>
            Повідомлення
            <template v-if="msgs[r.target_id]">від <span translate="no">{{ profileOf(msgs[r.target_id]!.author_id)?.name }}</span> у <NuxtLink :to="`/teams/${msgs[r.target_id]!.team_id}?tab=chat`"><span translate="no">{{ getTeam(msgs[r.target_id]!.team_id)?.title }}</span></NuxtLink>:
              <q>{{ msgs[r.target_id]!.body || msgs[r.target_id]!.file_name || '(вкладення)' }}</q></template>
            <span v-else class="muted">(вже видалене)</span>
          </template>
        </div>
        <div v-if="r.resolution" class="muted small">Рішення: <span translate="no">{{ r.resolution }}</span></div>
      </div>
      <div v-if="r.status === 'open'" class="acts">
        <button v-if="r.target_type === 'team' && getTeam(Number(r.target_id))" class="btn btn-ghost sm danger" :disabled="busy" @click="deleteTeam(r)">Видалити команду</button>
        <button v-if="r.target_type === 'message' && msgs[r.target_id]" class="btn btn-ghost sm danger" :disabled="busy" @click="deleteMessage(r)">Видалити повідомлення</button>
        <button v-if="r.target_type === 'profile' && profileOf(r.target_id)" class="btn btn-ghost sm danger" :disabled="busy" @click="ban(r)">Заблокувати</button>
        <button class="btn btn-ghost sm" :disabled="busy" @click="resolve(r, 'resolved', 'Вирішено')">Вирішено</button>
        <button class="linkish" :disabled="busy" @click="resolve(r, 'dismissed', 'Порушення не знайдено')">Відхилити</button>
      </div>
    </div>

    <details v-if="banned.length" class="banned">
      <summary>Заблоковані ({{ banned.length }})</summary>
      <div v-for="b in banned" :key="b.email" class="row">
        <span><span translate="no">{{ b.email }}</span> <span class="muted small">· {{ b.reason }} · {{ fmtDate(b.created_at) }}</span></span>
        <button class="linkish" @click="unban(b.email)">Розблокувати</button>
      </div>
    </details>
  </div>
</template>

<style scoped>
.head { display: flex; justify-content: space-between; align-items: center; gap: 12px; flex-wrap: wrap; }
.check { display: flex; gap: 6px; align-items: center; font-weight: 500; margin: 0; }
.check input { width: auto; }
.rep { display: flex; gap: 12px; padding: 12px 0; border-top: 1px solid var(--line); align-items: flex-start; flex-wrap: wrap; }
.grow { flex: 1; min-width: 240px; }
.target { margin-top: 4px; font-size: 14px; }
q { color: var(--ink); }
.acts { display: flex; gap: 6px; flex-wrap: wrap; align-items: center; }
.sm { padding: 5px 10px; font-size: 13px; }
.small { font-size: 13px; }
.danger { color: var(--red); }
.open { color: var(--warn); font-weight: 600; }
.resolved { color: var(--ok); }
.linkish { background: none; border: none; color: var(--muted); font: inherit; font-size: 13px; cursor: pointer; text-decoration: underline; }
.banned { margin-top: 16px; }
.banned summary { cursor: pointer; font-weight: 600; }
.row { display: flex; justify-content: space-between; padding: 6px 0; gap: 8px; }
.err { color: var(--red); font-weight: 600; }
</style>
