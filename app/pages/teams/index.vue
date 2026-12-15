<script setup lang="ts">
import type { Role } from '~/utils/types'

const { state, myTeams } = useLanka()
const { state: auth } = useAuth()
const recs = computed(() => {
  const me = auth.value.me
  if (!me || me.app_role !== 'student') return []
  const exclude = new Set([...myTeams.value.map(t => t.id),
    ...state.value.applications.filter(a => a.profile_id === me.id && a.status === 'pending').map(a => a.team_id)])
  return recommendTeams(me, state.value.teams, exclude)
})
const route = useRoute()
const q = ref('')
const role = ref<Role | ''>((route.query.role as Role) || '')
const stack = ref('')
const sort = ref<'new' | 'deadline'>('new')
const openOnly = ref(true)
const PAGE = 12
const shown = ref(PAGE)

const allStack = computed(() => [...new Set(state.value.teams.filter(t => t.assignment_id === null).flatMap(t => t.stack))].sort())
const filtered = computed(() => {
  const s = q.value.trim().toLowerCase()
  const list = state.value.teams.filter(t => t.assignment_id === null &&
    (!s || t.title.toLowerCase().includes(s) || t.description.toLowerCase().includes(s) || t.discipline.toLowerCase().includes(s))
    && (!role.value || t.open_roles.includes(role.value))
    && (!stack.value || t.stack.includes(stack.value))
    && (!openOnly.value || (t.status === 'recruiting' && t.open_roles.length > 0)))
  return sort.value === 'deadline'
    ? [...list].sort((a, b) => (a.deadline ?? '9999').localeCompare(b.deadline ?? '9999'))
    : list
})
watch([q, role, stack, sort, openOnly], () => { shown.value = PAGE })
const reset = () => { q.value = ''; role.value = ''; stack.value = ''; openOnly.value = true }
</script>

<template>
  <div class="container page">
    <div class="head">
      <div><h1>Команди</h1><p class="muted">Знайди команду, якій бракує саме тебе</p></div>
      <NuxtLink to="/teams/new" class="btn btn-primary">+ Створити команду</NuxtLink>
    </div>

    <section v-if="recs.length" class="recs" aria-labelledby="recs-h">
      <h2 id="recs-h">Тобі підійдуть</h2>
      <div class="grid-3">
        <div v-for="r in recs" :key="r.team.id" class="rec">
          <TeamCard :team="r.team" />
          <div class="why">✦ {{ r.reasons.join(' · ') }}</div>
        </div>
      </div>
    </section>

    <div class="card filters">
      <input v-model="q" placeholder="Пошук за назвою, описом або дисципліною…" aria-label="Пошук команд">
      <div>
        <div class="label">Кого шукають</div>
        <div class="chips">
          <button class="chip pick" :class="{ 'chip-on': !role }" @click="role = ''">Усі</button>
          <button v-for="r in ROLES" :key="r" class="chip pick" :class="{ 'chip-on': role === r }" @click="role = r">{{ r }}</button>
        </div>
      </div>
      <div class="row">
        <select v-model="stack" aria-label="Стек"><option value="">Будь-який стек</option><option v-for="s in allStack" :key="s" :value="s">{{ s }}</option></select>
        <select v-model="sort" aria-label="Сортування"><option value="new">Спершу нові</option><option value="deadline">За дедлайном</option></select>
        <label class="check"><input v-model="openOnly" type="checkbox"> Лише з відкритими ролями</label>
        <button class="btn btn-ghost" @click="reset">Скинути</button>
      </div>
    </div>

    <div v-if="!state.ready" class="grid-3 mt">
      <div v-for="i in 6" :key="i" class="card skeleton" />
    </div>
    <template v-else>
      <p class="muted count">Знайдено: {{ filtered.length }}</p>
      <div v-if="filtered.length" class="grid-3">
        <TeamCard v-for="t in filtered.slice(0, shown)" :key="t.id" :team="t" />
      </div>
      <div v-else class="card empty">
        <h3>Нічого не знайшлося</h3>
        <p class="muted">Зміни фільтри або створи власну команду.</p>
        <NuxtLink to="/teams/new" class="btn btn-primary">Створити команду</NuxtLink>
      </div>
      <div v-if="filtered.length > shown" class="more"><button class="btn btn-ghost" @click="shown += PAGE">Показати ще</button></div>
    </template>
  </div>
</template>

<style scoped>
.page { padding-top: 32px; }
.head { display: flex; justify-content: space-between; align-items: flex-start; gap: 16px; flex-wrap: wrap; margin-bottom: 20px; }
.recs { margin-bottom: 24px; }
.recs h2 { font-size: 18px; margin-bottom: 10px; }
.rec { display: flex; flex-direction: column; gap: 6px; }
.why { font-size: 13px; color: var(--ok); font-weight: 600; padding: 0 4px; }
.filters { display: flex; flex-direction: column; gap: 14px; }
.label { font-size: 13px; color: var(--muted); margin-bottom: 6px; }
.pick { border: none; cursor: pointer; font: inherit; font-size: 13px; }
.row { display: flex; gap: 10px; flex-wrap: wrap; align-items: center; }
.row select { max-width: 220px; }
.check { display: flex; gap: 8px; align-items: center; font-weight: 500; margin: 0; }
.check input { width: auto; }
.count { margin: 16px 0 10px; font-size: 14px; }
.empty { text-align: center; padding: 40px; }
.more { text-align: center; margin-top: 20px; }
.mt { margin-top: 20px; }
.skeleton { height: 200px; background: linear-gradient(90deg, #f3f4f6, #fafafa, #f3f4f6); background-size: 200% 100%; animation: sh 1.2s infinite; }
@keyframes sh { to { background-position: -200% 0; } }
</style>
