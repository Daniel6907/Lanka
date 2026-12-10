<script setup lang="ts">
import { ROLES, type Role } from '~/data/mock'

const { createTeam, me } = useLanka()
const busy = ref(false)

const title = ref('')
const description = ref('')
const discipline = ref('')
const stackInput = ref('')
const deadline = ref('')
const openRoles = ref<Role[]>([])
const error = ref('')

const toggle = (r: Role) => {
  openRoles.value = openRoles.value.includes(r)
    ? openRoles.value.filter(x => x !== r)
    : [...openRoles.value, r]
}

const submit = async () => {
  if (!title.value.trim() || !description.value.trim()) { error.value = 'Вкажи назву та опис проєкту.'; return }
  if (!openRoles.value.length) { error.value = 'Обери хоча б одну роль, яку шукаєш.'; return }
  if (!me.value) { await navigateTo('/join'); return }
  busy.value = true
  let id: number
  try {
  id = await createTeam({
    title: title.value.trim(),
    description: description.value.trim(),
    discipline: discipline.value.trim() || 'Власний проєкт',
    stack: stackInput.value.split(',').map(s => s.trim()).filter(Boolean),
    openRoles: openRoles.value,
    deadline: deadline.value || new Date(Date.now() + 30 * 864e5).toISOString().slice(0, 10),
  })
  } catch (e) { error.value = (e as Error).message; busy.value = false; return }
  await navigateTo(`/teams/${id}`)
}
</script>

<template>
  <div class="container page">
    <NuxtLink to="/teams" class="muted back">← До всіх команд</NuxtLink>
    <div class="card form">
      <h1>Створити команду</h1>
      <p class="muted">Опиши проєкт і вкажи, кого бракує. Ти станеш капітаном: зможеш приймати й відхиляти заявки.</p>

      <div class="field">
        <label for="t">Назва проєкту</label>
        <input id="t" v-model="title" placeholder="Напр. CampusMap — мапа корпусів">
      </div>
      <div class="field">
        <label for="d">Опис і MVP</label>
        <textarea id="d" v-model="description" rows="4" placeholder="Яку проблему вирішує, що входить у першу версію…" />
      </div>
      <div class="two">
        <div class="field">
          <label for="disc">Дисципліна</label>
          <input id="disc" v-model="discipline" placeholder="Менеджмент проєктів ПЗ">
        </div>
        <div class="field">
          <label for="dl">Дедлайн</label>
          <input id="dl" v-model="deadline" type="date">
        </div>
      </div>
      <div class="field">
        <label for="s">Стек (через кому)</label>
        <input id="s" v-model="stackInput" placeholder="React, NestJS, PostgreSQL">
      </div>
      <div class="field">
        <label>Кого шукаєте</label>
        <div class="chips">
          <button v-for="r in ROLES" :key="r" type="button" class="chip pick" :class="{ 'chip-on': openRoles.includes(r) }" @click="toggle(r)">{{ r }}</button>
        </div>
      </div>

      <p v-if="error" class="err">{{ error }}</p>
      <button class="btn btn-primary" :disabled="busy" @click="submit">{{ busy ? 'Публікую…' : 'Опублікувати команду' }}</button>
    </div>
  </div>
</template>

<style scoped>
.page { padding-top: 24px; }
.back { display: inline-block; margin-bottom: 16px; text-decoration: none; }
.form { max-width: 680px; }
.two { display: grid; grid-template-columns: 1fr 1fr; gap: 12px; }
@media (max-width: 560px) { .two { grid-template-columns: 1fr; } }
.pick { border: none; cursor: pointer; font: inherit; font-size: 13px; }
.err { color: var(--red); font-weight: 600; }
</style>
