<script setup lang="ts">
import { ROLES, type Role } from '~/data/mock'

const { state } = useLanka()
const route = useRoute()

const q = ref('')
const role = ref<Role | ''>((route.query.role as Role) || '')
const stack = ref('')

const allStack = computed(() => [...new Set(state.value.teams.flatMap(t => t.stack))].sort())

const filtered = computed(() => {
  const s = q.value.trim().toLowerCase()
  return state.value.teams.filter(t =>
    (!s || t.title.toLowerCase().includes(s) || t.description.toLowerCase().includes(s) || t.discipline.toLowerCase().includes(s))
    && (!role.value || t.openRoles.includes(role.value))
    && (!stack.value || t.stack.includes(stack.value)),
  )
})

const resetFilters = () => { q.value = ''; role.value = ''; stack.value = '' }
</script>

<template>
  <div class="container page">
    <div class="head">
      <div>
        <h1>Команди</h1>
        <p class="muted">Знайди команду, якій бракує саме тебе</p>
      </div>
      <NuxtLink to="/teams/new" class="btn btn-primary">+ Створити команду</NuxtLink>
    </div>

    <div class="card filters">
      <input v-model="q" placeholder="Пошук за назвою, описом або дисципліною…">
      <div>
        <div class="label">Кого шукають</div>
        <div class="chips">
          <button class="chip pick" :class="{ 'chip-on': !role }" @click="role = ''">Усі</button>
          <button v-for="r in ROLES" :key="r" class="chip pick" :class="{ 'chip-on': role === r }" @click="role = r">{{ r }}</button>
        </div>
      </div>
      <div class="row">
        <select v-model="stack">
          <option value="">Будь-який стек</option>
          <option v-for="s in allStack" :key="s" :value="s">{{ s }}</option>
        </select>
        <button class="btn btn-ghost" @click="resetFilters">Скинути</button>
      </div>
    </div>

    <p class="muted count">Знайдено: {{ filtered.length }}</p>

    <div v-if="filtered.length" class="grid-3">
      <TeamCard v-for="t in filtered" :key="t.id" :team="t" />
    </div>
    <div v-else class="card empty">
      <h3>Нічого не знайшлося</h3>
      <p class="muted">Спробуй змінити фільтри або створи власну команду.</p>
      <NuxtLink to="/teams/new" class="btn btn-primary">Створити команду</NuxtLink>
    </div>
  </div>
</template>

<style scoped>
.page { padding-top: 32px; }
.head { display: flex; justify-content: space-between; align-items: flex-start; gap: 16px; flex-wrap: wrap; margin-bottom: 20px; }
.filters { display: flex; flex-direction: column; gap: 14px; }
.label { font-size: 13px; color: var(--muted); margin-bottom: 6px; }
.pick { border: none; cursor: pointer; font: inherit; font-size: 13px; }
.row { display: flex; gap: 10px; }
.row select { max-width: 260px; }
.count { margin: 16px 0 10px; font-size: 14px; }
.empty { text-align: center; padding: 40px; }
</style>
