<script setup lang="ts">
const route = useRoute()
const { state, profileOf } = useLanka()
const p = computed(() => profileOf(route.params.id as string))
const teams = computed(() => {
  const ids = new Set(state.value.members.filter(m => m.profile_id === p.value?.id).map(m => m.team_id))
  return state.value.teams.filter(t => ids.has(t.id))
})
</script>

<template>
  <div class="container page">
    <div v-if="!state.ready" class="muted">Завантаження…</div>
    <div v-else-if="!p" class="card"><h2>Профіль не знайдено</h2></div>
    <div v-else class="card box">
      <div class="head">
        <Avatar :name="p.name" :src="p.avatar_url" :size="72" />
        <div>
          <h1>{{ p.name }}</h1>
          <div class="muted">{{ ROLE_LABELS[p.team_role] }}<span v-if="p.course"> · {{ p.course }} курс</span><span v-if="p.app_role !== 'student'"> · {{ APP_ROLE_LABELS[p.app_role] }}</span></div>
        </div>
      </div>
      <p v-if="p.bio">{{ p.bio }}</p>
      <div class="chips"><span v-for="s in p.skills" :key="s" class="chip">{{ s }}</span></div>
      <p v-if="p.telegram" class="tg">Telegram: <a :href="`https://t.me/${p.telegram}`" target="_blank" rel="noopener">@{{ p.telegram }}</a></p>
      <InviteForm :profile-id="p.id" />
      <h2>Команди</h2>
      <p v-if="!teams.length" class="muted">Поки ні в одній команді.</p>
      <div class="grid-3"><TeamCard v-for="t in teams" :key="t.id" :team="t" /></div>
    </div>
  </div>
</template>

<style scoped>
.page { padding-top: 32px; }
.head { display: flex; gap: 16px; align-items: center; margin-bottom: 12px; }
.tg { margin-top: 12px; }
h2 { margin-top: 24px; }
</style>
