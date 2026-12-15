<script setup lang="ts">
import type { AppRole } from '~/utils/types'

interface Platform { users: number, teachers: number, teams: number, assignments: number, applications: Record<string, number> | null, median_hours_to_decision: number | null, signups: { day: string, count: number }[] }

const sb = useSupabase()
const { state, reload } = useLanka()
const { state: auth } = useAuth()
const p = ref<Platform | null>(null)
const error = ref('')
const q = ref('')

const load = async () => {
  const { data, error: e } = await sb.rpc('platform_analytics')
  if (e) error.value = humanError(e); else p.value = data as Platform
}
onMounted(load)

const apps = computed(() => p.value?.applications ?? {})
const appsTotal = computed(() => Object.values(apps.value).reduce((s, n) => s + n, 0))
const acceptRate = computed(() => {
  const decided = (apps.value.accepted ?? 0) + (apps.value.rejected ?? 0)
  return decided ? Math.round((apps.value.accepted ?? 0) / decided * 100) : 0
})
const signups = computed(() => (p.value?.signups ?? []).map(d => ({ label: d.day.slice(8, 10), value: d.count })))
const users = computed(() => {
  const s = q.value.trim().toLowerCase()
  return state.value.profiles.filter(u => !s || u.name.toLowerCase().includes(s) || u.email.includes(s))
})
const setRole = async (id: string, r: AppRole) => {
  error.value = ''
  const { error: e } = await sb.rpc('set_app_role', { p: id, r })
  if (e) error.value = humanError(e); else { await reload(); await load() }
}
</script>

<template>
  <div class="container page">
    <h1>Адмін-панель</h1>
    <p v-if="error" class="card err" role="alert">{{ error }}</p>

    <div v-if="p" class="kpis">
      <div class="card kpi"><b>{{ p.users }}</b><span>користувачів</span></div>
      <div class="card kpi"><b>{{ p.teams }}</b><span>команд</span></div>
      <div class="card kpi"><b>{{ appsTotal }}</b><span>заявок · {{ acceptRate }}% прийнято</span></div>
      <div class="card kpi"><b>{{ p.median_hours_to_decision ?? '—' }}<small v-if="p.median_hours_to_decision !== null"> год</small></b><span>медіана до рішення по заявці</span></div>
    </div>
    <div v-if="p" class="card"><BarChart :data="signups" title="Реєстрації за 30 днів" /></div>

    <ReportsQueue class="mt" />

    <div class="card mt">
      <h2>Користувачі й ролі</h2>
      <p class="muted small">Роль «Викладач» дає доступ до кабінету викладача: створення завдань і аналітики своїх команд.</p>
      <input v-model="q" placeholder="Пошук за ім’ям або поштою" aria-label="Пошук користувачів" class="search">
      <div class="table-wrap">
        <table class="tbl">
          <thead><tr><th>Користувач</th><th>Пошта</th><th>Роль у платформі</th></tr></thead>
          <tbody>
            <tr v-for="u in users" :key="u.id">
              <td><NuxtLink :to="`/u/${u.id}`"><span translate="no">{{ u.name }}</span></NuxtLink></td>
              <td class="muted"><span translate="no">{{ u.email }}</span></td>
              <td>
                <select :value="u.app_role" :disabled="u.id === auth.me?.id" :aria-label="`Роль для ${u.name}`" @change="setRole(u.id, ($event.target as HTMLSelectElement).value as AppRole)">
                  <option value="student">Студент</option><option value="teacher">Викладач</option><option value="admin">Адмін</option>
                </select>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>
  </div>
</template>

<style scoped>
.page { padding-top: 32px; }
.kpis { display: grid; grid-template-columns: repeat(4, 1fr); gap: 12px; margin: 16px 0; }
@media (max-width: 760px) { .kpis { grid-template-columns: 1fr 1fr; } }
.kpi { display: flex; flex-direction: column; }
.kpi b { font-size: 28px; color: var(--red); }
.kpi small { font-size: 14px; }
.kpi span { color: var(--muted); font-size: 13px; }
.mt { margin-top: 16px; }
.small { font-size: 13px; }
.search { margin: 8px 0 12px; max-width: 360px; }
.table-wrap { overflow-x: auto; }
.tbl { width: 100%; border-collapse: collapse; font-size: 14px; }
.tbl th { text-align: left; padding: 8px; border-bottom: 1px solid var(--line); }
.tbl td { padding: 8px; border-bottom: 1px solid var(--line); }
.tbl select { width: auto; padding: 4px 8px; }
.err { color: var(--red); font-weight: 600; }
</style>
