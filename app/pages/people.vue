<script setup lang="ts">
import type { Role } from '~/utils/types'
const { state } = useLanka()
const q = ref('')
const role = ref<Role | ''>('')
const freeOnly = ref(false)
const inTeam = computed(() => new Set(state.value.members.map(m => m.profile_id)))
const list = computed(() => {
  const s = q.value.trim().toLowerCase()
  return state.value.profiles.filter(p => p.onboarded && p.app_role === 'student'
    && (!role.value || p.team_role === role.value)
    && (!freeOnly.value || !inTeam.value.has(p.id))
    && (!s || p.name.toLowerCase().includes(s) || p.skills.some(k => k.toLowerCase().includes(s))))
})
</script>

<template>
  <div class="container page">
    <h1>Люди</h1>
    <p class="muted">Знайди тіммейта за роллю чи навичкою.</p>
    <div class="card filters">
      <input v-model="q" placeholder="Ім’я або навичка: React, Figma…" aria-label="Пошук людей">
      <div class="chips">
        <button class="chip pick" :class="{ 'chip-on': !role }" @click="role = ''">Усі</button>
        <button v-for="r in ROLES" :key="r" class="chip pick" :class="{ 'chip-on': role === r }" @click="role = r">{{ r }}</button>
      </div>
      <label class="check"><input v-model="freeOnly" type="checkbox"> Лише без команди</label>
    </div>
    <p class="muted count">Знайдено: {{ list.length }}</p>
    <div class="grid-3">
      <NuxtLink v-for="p in list" :key="p.id" :to="`/u/${p.id}`" class="card person">
        <Avatar :name="p.name" :src="p.avatar_url" :size="44" />
        <div>
          <b><span translate="no">{{ p.name }}</span></b>
          <div class="muted small">{{ ROLE_LABELS[p.team_role] }}<span v-if="p.course"> · {{ p.course }} курс</span></div>
          <div class="chips mt"><span v-for="s in p.skills.slice(0, 4)" :key="s" class="chip">{{ s }}</span></div>
        </div>
      </NuxtLink>
    </div>
  </div>
</template>

<style scoped>
.page { padding-top: 32px; }
.filters { display: flex; flex-direction: column; gap: 12px; margin-top: 16px; }
.pick { border: none; cursor: pointer; font: inherit; font-size: 13px; }
.check { display: flex; gap: 8px; align-items: center; font-weight: 500; }
.check input { width: auto; }
.count { margin: 16px 0 10px; font-size: 14px; }
.person { display: flex; gap: 12px; text-decoration: none; }
.small { font-size: 13px; }
.mt { margin-top: 6px; }
</style>
