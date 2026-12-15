<script setup lang="ts">
import type { Assignment, Role } from '~/utils/types'

interface TeamStat { id: number, title: string, max: number | null, members: number, tasks_total: number, tasks_done: number, messages: number, last_activity: string | null }
interface Analytics { students: number, without_team: number, teams: TeamStat[], activity: { day: string, messages: number, tasks: number }[] }

const route = useRoute()
const id = Number(route.params.id)
const sb = useSupabase()
const lanka = useLanka()
const { state, membersOf, profileOf, isMember } = lanka
const { state: auth, isAdmin } = useAuth()

const a = ref<Assignment | null>(null)
const students = ref<string[]>([])
const stats = ref<Analytics | null>(null)
const error = ref('')
const loaded = ref(false)

const isTeacher = computed(() => !!a.value && (a.value.teacher_id === auth.value.me?.id || isAdmin.value))
const teams = computed(() => state.value.teams.filter(t => t.assignment_id === id).sort((x, y) => x.id - y.id))
const myTeam = computed(() => teams.value.find(t => isMember(t.id)))
const inTeam = computed(() => new Set(teams.value.flatMap(t => membersOf(t.id).map(m => m.profile_id))))
const free = computed(() => students.value.filter(s => !inTeam.value.has(s)))
const shareLink = computed(() => a.value ? `${location.origin}${useRuntimeConfig().app.baseURL}assignments?code=${a.value.join_code}` : '')

const load = async () => {
  const [ra, rs] = await Promise.all([
    sb.from('assignments').select('*').eq('id', id).maybeSingle(),
    sb.from('assignment_students').select('profile_id').eq('assignment_id', id),
  ])
  if (ra.error) error.value = humanError(ra.error)
  a.value = ra.data as Assignment | null
  students.value = (rs.data ?? []).map(r => r.profile_id)
  if (isTeacher.value) {
    const { data, error: e } = await sb.rpc('assignment_analytics', { a: id })
    if (e) error.value = humanError(e); else stats.value = data as Analytics
  }
  loaded.value = true
}
let iv: ReturnType<typeof setInterval> | null = null
onMounted(() => { load(); iv = setInterval(load, 30000) })
onBeforeUnmount(() => { if (iv) clearInterval(iv) })
watch(() => [state.value.members.length, state.value.teams.length], load)

const stat = (teamId: number) => stats.value?.teams.find(t => t.id === teamId)
const activity = computed(() => (stats.value?.activity ?? []).map(d => ({ label: d.day.slice(8, 10) + '.' + d.day.slice(5, 7), value: d.messages + d.tasks })))
const filled = computed(() => {
  const total = teams.value.reduce((s, t) => s + (t.max_size ?? 0), 0)
  const taken = teams.value.reduce((s, t) => s + membersOf(t.id).length, 0)
  return total ? Math.round(taken / total * 100) : 0
})
const tasksPct = computed(() => {
  const tot = stats.value?.teams.reduce((s, t) => s + t.tasks_total, 0) ?? 0
  const done = stats.value?.teams.reduce((s, t) => s + t.tasks_done, 0) ?? 0
  return tot ? Math.round(done / tot * 100) : 0
})
const ago = (d: string | null) => {
  if (!d) return 'ще не було'
  const h = Math.round((Date.now() - new Date(d).getTime()) / 36e5)
  return h < 1 ? 'щойно' : h < 24 ? `${h} год тому` : `${Math.round(h / 24)} дн тому`
}
const copied = ref(false)
const copy = async () => { await navigator.clipboard.writeText(shareLink.value); copied.value = true; setTimeout(() => (copied.value = false), 1500) }
const busy = ref(false)
const join = async (teamId: number, r: Role) => {
  busy.value = true; error.value = ''
  try { await lanka.joinTeamRole(teamId, r); await navigateTo(`/teams/${teamId}`) } catch (e) { error.value = (e as Error).message } finally { busy.value = false }
}
const removeAssignment = async () => {
  if (!confirm('Видалити завдання разом з усіма його командами, задачами й чатами?')) return
  const { error: e } = await sb.from('assignments').delete().eq('id', id)
  if (e) error.value = humanError(e); else { await lanka.reload(); await navigateTo('/teacher') }
}
</script>

<template>
  <div class="container page">
    <div v-if="!loaded" class="muted">Завантаження…</div>
    <div v-else-if="!a" class="card"><h2>Завдання не знайдено</h2><p class="muted">Приєднайся до нього за кодом від викладача на сторінці <NuxtLink to="/assignments">Завдання</NuxtLink>.</p></div>

    <template v-else>
      <div class="muted small"><span translate="no">{{ a.discipline }}</span><span v-if="a.group_name"> · <span translate="no">{{ a.group_name }}</span></span> · дедлайн {{ fmtDate(a.deadline) }}</div>
      <h1><span translate="no">{{ a.title }}</span></h1>
      <p v-if="a.description" class="pre"><span translate="no">{{ a.description }}</span></p>
      <p v-if="error" class="card err" role="alert">{{ error }}</p>

      <!-- Teacher dashboard -->
      <template v-if="isTeacher">
        <div class="card share">
          <div><div class="muted small">Код для студентів</div><div class="code">{{ a.join_code }}</div></div>
          <div class="grow"><div class="muted small">Або посилання</div><input :value="shareLink" readonly aria-label="Посилання на завдання" @focus="($event.target as HTMLInputElement).select()"></div>
          <button class="btn btn-primary" @click="copy">{{ copied ? 'Скопійовано' : 'Копіювати' }}</button>
        </div>

        <div class="kpis">
          <div class="card kpi"><b>{{ students.length }}</b><span>студентів приєдналось</span></div>
          <div class="card kpi"><b>{{ free.length }}</b><span>ще без команди</span></div>
          <div class="card kpi"><b>{{ filled }}%</b><span>місць у командах зайнято</span></div>
          <div class="card kpi"><b>{{ tasksPct }}%</b><span>задач виконано</span></div>
        </div>

        <div class="card">
          <h2>Команди</h2>
          <div class="table-wrap">
            <table class="tbl">
              <thead><tr><th>Команда</th><th>Склад</th><th>Вільні ролі</th><th>Задачі</th><th class="num">Повідомлень</th><th>Активність</th></tr></thead>
              <tbody>
                <tr v-for="t in teams" :key="t.id">
                  <td><NuxtLink :to="`/teams/${t.id}`"><b><span translate="no">{{ t.title }}</span></b></NuxtLink></td>
                  <td>
                    <div class="ppl">
                      <NuxtLink v-for="m in membersOf(t.id)" :key="m.profile_id" :to="`/u/${m.profile_id}`" :title="`${profileOf(m.profile_id)?.name} · ${m.role}`"><Avatar :name="profileOf(m.profile_id)?.name" :src="profileOf(m.profile_id)?.avatar_url" :size="26" /></NuxtLink>
                      <span class="muted small">{{ membersOf(t.id).length }}/{{ t.max_size }}</span>
                    </div>
                  </td>
                  <td><span v-for="r in t.open_roles" :key="r" class="chip chip-role sm">{{ r }}</span><span v-if="!t.open_roles.length" class="muted small">—</span></td>
                  <td>
                    <div class="prog"><div class="bar"><span :style="{ width: (stat(t.id)?.tasks_total ? stat(t.id)!.tasks_done / stat(t.id)!.tasks_total * 100 : 0) + '%' }" /></div>
                      <span class="muted small">{{ stat(t.id)?.tasks_done ?? 0 }}/{{ stat(t.id)?.tasks_total ?? 0 }}</span></div>
                  </td>
                  <td class="num">{{ stat(t.id)?.messages ?? 0 }}</td>
                  <td class="muted small">{{ ago(stat(t.id)?.last_activity ?? null) }}</td>
                </tr>
              </tbody>
            </table>
          </div>
        </div>

        <div class="two">
          <div class="card"><BarChart :data="activity" title="Активність за 14 днів (повідомлення + виконані задачі)" /></div>
          <div class="card">
            <h2>Без команди ({{ free.length }})</h2>
            <p v-if="!free.length" class="muted">Усі, хто приєднався, уже в командах.</p>
            <NuxtLink v-for="s in free" :key="s" :to="`/u/${s}`" class="person">
              <Avatar :name="profileOf(s)?.name" :src="profileOf(s)?.avatar_url" :size="28" />
              <span><span translate="no">{{ profileOf(s)?.name }}</span></span><span class="muted small">{{ profileOf(s)?.team_role }}</span>
            </NuxtLink>
          </div>
        </div>
        <button class="btn btn-ghost danger" @click="removeAssignment">Видалити завдання</button>
      </template>

      <!-- Student view -->
      <template v-else>
        <div v-if="myTeam" class="card ok">Ти в команді <NuxtLink :to="`/teams/${myTeam.id}`"><b><span translate="no">{{ myTeam.title }}</span></b></NuxtLink>.</div>
        <p v-else class="muted">Обери команду і вільну роль. Першим, хто займе роль, стає капітаном команди.</p>
        <div class="grid-3 mt">
          <div v-for="t in teams" :key="t.id" class="card">
            <NuxtLink :to="`/teams/${t.id}`"><h3><span translate="no">{{ t.title }}</span></h3></NuxtLink>
            <div class="ppl">
              <Avatar v-for="m in membersOf(t.id)" :key="m.profile_id" :name="profileOf(m.profile_id)?.name" :src="profileOf(m.profile_id)?.avatar_url" :size="26" />
              <span class="muted small">{{ membersOf(t.id).length }}/{{ t.max_size }}</span>
            </div>
            <div v-for="r in t.open_roles" :key="r" class="slot">
              <span>{{ r }}</span>
              <button v-if="!myTeam" class="btn btn-primary sm" :disabled="busy" @click="join(t.id, r)">Зайняти</button>
            </div>
            <p v-if="!t.open_roles.length" class="muted small">Команда зібрана</p>
          </div>
        </div>
      </template>
    </template>
  </div>
</template>

<style scoped>
.page { padding-top: 32px; }
.pre { white-space: pre-wrap; }
.small { font-size: 13px; }
.share { display: flex; gap: 16px; align-items: flex-end; flex-wrap: wrap; margin: 16px 0; }
.code { font-size: 28px; font-weight: 800; letter-spacing: 3px; color: var(--red); }
.grow { flex: 1; min-width: 220px; }
.kpis { display: grid; grid-template-columns: repeat(4, 1fr); gap: 12px; margin-bottom: 16px; }
@media (max-width: 760px) { .kpis { grid-template-columns: 1fr 1fr; } }
.kpi { display: flex; flex-direction: column; }
.kpi b { font-size: 28px; color: var(--red); }
.kpi span { color: var(--muted); font-size: 13px; }
.table-wrap { overflow-x: auto; }
.tbl { width: 100%; border-collapse: collapse; font-size: 14px; }
.tbl th { text-align: left; font-weight: 700; padding: 8px; border-bottom: 1px solid var(--line); white-space: nowrap; }
.tbl td { padding: 10px 8px; border-bottom: 1px solid var(--line); vertical-align: middle; }
.num { text-align: right; }
.ppl { display: flex; align-items: center; gap: 2px; flex-wrap: wrap; }
.chip.sm { font-size: 11px; margin: 1px; }
.prog { display: flex; align-items: center; gap: 6px; }
.bar { width: 80px; height: 6px; background: #f3f4f6; border-radius: 999px; overflow: hidden; }
.bar span { display: block; height: 100%; background: var(--ok); }
.two { display: grid; grid-template-columns: 1.4fr 1fr; gap: 16px; margin: 16px 0; }
@media (max-width: 860px) { .two { grid-template-columns: 1fr; } }
.person { display: flex; gap: 8px; align-items: center; padding: 6px 0; text-decoration: none; }
.slot { display: flex; justify-content: space-between; align-items: center; padding: 8px 0; border-top: 1px solid var(--line); }
.sm { padding: 5px 10px; font-size: 13px; }
.mt { margin-top: 16px; }
.ok { background: #dcfce7; color: var(--ok); }
.err { color: var(--red); font-weight: 600; }
.danger { color: var(--red); }
h2 { margin-bottom: 12px; }
</style>
