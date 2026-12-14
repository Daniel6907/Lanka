<script setup lang="ts">
import type { Role } from '~/utils/types'

const { createTeam } = useLanka()
const { state: auth } = useAuth()
const title = ref('')
const description = ref('')
const discipline = ref('')
const stackInput = ref('')
const deadline = ref('')
const myRole = ref<Role>(auth.value.me?.team_role ?? 'PM')
const openRoles = ref<Role[]>([])
const error = ref('')
const busy = ref(false)

const toggle = (r: Role) => {
  openRoles.value = openRoles.value.includes(r) ? openRoles.value.filter(x => x !== r) : [...openRoles.value, r]
}
const submit = async () => {
  error.value = ''
  if (title.value.trim().length < 2) { error.value = 'Вкажи назву проєкту.'; return }
  if (!openRoles.value.length) { error.value = 'Обери хоча б одну роль, яку шукаєш.'; return }
  busy.value = true
  try {
    const id = await createTeam({
      title: title.value.trim(), description: description.value.trim(), discipline: discipline.value.trim(),
      stack: stackInput.value.split(',').map(s => s.trim()).filter(Boolean),
      openRoles: openRoles.value, deadline: deadline.value || null, myRole: myRole.value,
    })
    await navigateTo(`/teams/${id}`)
  } catch (e) { error.value = (e as Error).message; busy.value = false }
}
</script>

<template>
  <div class="container page">
    <NuxtLink to="/teams" class="muted back">← До всіх команд</NuxtLink>
    <form class="card form" @submit.prevent="submit">
      <h1>Створити команду</h1>
      <p class="muted">Ти станеш капітаном: зможеш приймати заявки й керувати складом.</p>
      <div class="field"><label for="t">Назва проєкту</label><input id="t" v-model="title" maxlength="120" placeholder="Напр. CampusMap — мапа корпусів"></div>
      <div class="field"><label for="d">Опис і MVP</label><textarea id="d" v-model="description" rows="4" maxlength="2000" placeholder="Яку проблему вирішує, що входить у першу версію…" /></div>
      <div class="two">
        <div class="field"><label for="disc">Дисципліна</label><input id="disc" v-model="discipline" maxlength="120" placeholder="Менеджмент проєктів ПЗ"></div>
        <div class="field"><label for="dl">Дедлайн</label><input id="dl" v-model="deadline" type="date"></div>
      </div>
      <div class="two">
        <div class="field"><label for="s">Стек (через кому)</label><input id="s" v-model="stackInput" placeholder="React, NestJS, PostgreSQL"></div>
        <div class="field"><label for="mr">Твоя роль</label><select id="mr" v-model="myRole"><option v-for="r in ROLES" :key="r" :value="r">{{ ROLE_LABELS[r] }}</option></select></div>
      </div>
      <div class="field">
        <span class="lbl">Кого шукаєте</span>
        <div class="chips">
          <button v-for="r in ROLES" :key="r" type="button" class="chip pick" :class="{ 'chip-on': openRoles.includes(r) }" :aria-pressed="openRoles.includes(r)" @click="toggle(r)">{{ r }}</button>
        </div>
      </div>
      <p v-if="error" class="err" role="alert">{{ error }}</p>
      <button class="btn btn-primary" :disabled="busy">{{ busy ? 'Публікую…' : 'Опублікувати команду' }}</button>
    </form>
  </div>
</template>

<style scoped>
.page { padding-top: 24px; }
.back { display: inline-block; margin-bottom: 16px; text-decoration: none; }
.form { max-width: 720px; }
.two { display: grid; grid-template-columns: 1fr 1fr; gap: 12px; }
@media (max-width: 560px) { .two { grid-template-columns: 1fr; } }
.lbl { display: block; font-weight: 600; margin-bottom: 6px; font-size: 14px; }
.pick { border: none; cursor: pointer; font: inherit; font-size: 13px; }
.err { color: var(--red); font-weight: 600; }
</style>
