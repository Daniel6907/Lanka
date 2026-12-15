<script setup lang="ts">
import type { Assignment, Role } from '~/utils/types'

const sb = useSupabase()
const { state: auth } = useAuth()
const list = ref<Assignment[]>([])
const error = ref('')
const load = async () => {
  const { data, error: e } = await sb.from('assignments').select('*').eq('teacher_id', auth.value.me!.id).order('created_at', { ascending: false })
  if (e) error.value = humanError(e); else list.value = data as Assignment[]
}
onMounted(load)

const f = reactive({ title: '', description: '', discipline: '', group: '', teamCount: 5, teamSize: 4, deadline: '' })
const roles = ref<Role[]>(['PM', 'Backend', 'Frontend', 'QA'])
const busy = ref(false)
const toggle = (r: Role) => { roles.value = roles.value.includes(r) ? roles.value.filter(x => x !== r) : [...roles.value, r] }
const create = async () => {
  error.value = ''
  if (f.title.trim().length < 3) { error.value = 'Назва завдання — хоча б 3 символи.'; return }
  if (!roles.value.length) { error.value = 'Обери ролі для команд.'; return }
  busy.value = true
  const { data, error: e } = await sb.rpc('create_assignment', {
    p_title: f.title.trim(), p_description: f.description.trim(), p_discipline: f.discipline.trim(), p_group: f.group.trim(),
    p_team_count: Number(f.teamCount), p_team_size: Number(f.teamSize), p_roles: roles.value, p_deadline: f.deadline || null,
  })
  busy.value = false
  if (e) { error.value = humanError(e); return }
  await navigateTo(`/assignments/${data}`)
}
</script>

<template>
  <div class="container page">
    <h1>Кабінет викладача</h1>
    <p class="muted">Створи завдання — Lanka одразу заведе потрібну кількість команд, а студенти приєднаються за кодом.</p>

    <div class="layout">
      <form class="card" @submit.prevent="create">
        <h2>Нове завдання</h2>
        <div class="field"><label for="a-t">Назва</label><input id="a-t" v-model="f.title" maxlength="120" placeholder="Курсовий проєкт: вебзастосунок"></div>
        <div class="field"><label for="a-d">Опис і вимоги</label><textarea id="a-d" v-model="f.description" rows="3" maxlength="2000" /></div>
        <div class="two">
          <div class="field"><label for="a-disc">Дисципліна</label><input id="a-disc" v-model="f.discipline" maxlength="120"></div>
          <div class="field"><label for="a-g">Група</label><input id="a-g" v-model="f.group" maxlength="60" placeholder="ІПЗс-24-1"></div>
        </div>
        <div class="three">
          <div class="field"><label for="a-n">Кількість команд</label><input id="a-n" v-model="f.teamCount" type="number" min="1" max="50"></div>
          <div class="field"><label for="a-s">Людей у команді</label><input id="a-s" v-model="f.teamSize" type="number" min="2" max="10"></div>
          <div class="field"><label for="a-dl">Дедлайн</label><input id="a-dl" v-model="f.deadline" type="date"></div>
        </div>
        <div class="field">
          <span class="lbl">Ролі в кожній команді</span>
          <div class="chips"><button v-for="r in ROLES" :key="r" type="button" class="chip pick" :class="{ 'chip-on': roles.includes(r) }" :aria-pressed="roles.includes(r)" @click="toggle(r)">{{ r }}</button></div>
        </div>
        <p v-if="error" class="err" role="alert">{{ error }}</p>
        <button class="btn btn-primary" :disabled="busy">{{ busy ? 'Створюю…' : `Створити завдання і ${f.teamCount} команд` }}</button>
      </form>

      <div class="card">
        <h2>Мої завдання</h2>
        <p v-if="!list.length" class="muted">Ще немає завдань.</p>
        <NuxtLink v-for="a in list" :key="a.id" :to="`/assignments/${a.id}`" class="row">
          <div><b><span translate="no">{{ a.title }}</span></b><div class="muted small">{{ a.group_name || 'без групи' }} · {{ a.team_count }} команд · код <code>{{ a.join_code }}</code></div></div>
          <span class="muted">→</span>
        </NuxtLink>
      </div>
    </div>
  </div>
</template>

<style scoped>
.page { padding-top: 32px; }
.layout { display: grid; grid-template-columns: 1.3fr 1fr; gap: 16px; align-items: start; margin-top: 16px; }
@media (max-width: 860px) { .layout { grid-template-columns: 1fr; } }
.two { display: grid; grid-template-columns: 1fr 1fr; gap: 12px; }
.three { display: grid; grid-template-columns: 1fr 1fr 1fr; gap: 12px; }
@media (max-width: 560px) { .two, .three { grid-template-columns: 1fr; } }
.lbl { display: block; font-weight: 600; margin-bottom: 6px; font-size: 14px; }
.pick { border: none; cursor: pointer; font: inherit; font-size: 13px; }
.row { display: flex; justify-content: space-between; align-items: center; padding: 12px 0; border-top: 1px solid var(--line); text-decoration: none; }
.small { font-size: 13px; }
.err { color: var(--red); font-weight: 600; }
</style>
