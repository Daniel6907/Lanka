<script setup lang="ts">
const route = useRoute()
const { state, profileOf } = useLanka()
const p = computed(() => profileOf(route.params.id as string))
const { state: auth } = useAuth()
const all = computed(() => {
  const ids = new Set(state.value.members.filter(m => m.profile_id === p.value?.id).map(m => m.team_id))
  return state.value.teams.filter(t => ids.has(t.id))
})
const teams = computed(() => all.value.filter(t => t.status !== 'done'))
const portfolio = computed(() => all.value.filter(t => t.status === 'done').sort((a, b) => (b.completed_at ?? '').localeCompare(a.completed_at ?? '')))
const roleIn = (teamId: number) => state.value.members.find(m => m.team_id === teamId && m.profile_id === p.value?.id)?.role
</script>

<template>
  <div class="container page">
    <div v-if="!state.ready" class="muted">Завантаження…</div>
    <div v-else-if="!p" class="card"><h2>Профіль не знайдено</h2></div>
    <div v-else class="card box">
      <div class="head">
        <Avatar :name="p.name" :src="p.avatar_url" :size="72" />
        <div>
          <h1><span translate="no">{{ p.name }}</span></h1>
          <div class="muted">{{ ROLE_LABELS[p.team_role] }}<span v-if="p.course"> · {{ p.course }} курс</span><span v-if="p.app_role !== 'student'"> · {{ APP_ROLE_LABELS[p.app_role] }}</span></div>
        </div>
      </div>
      <p v-if="p.bio"><span translate="no">{{ p.bio }}</span></p>
      <div class="chips"><span v-for="s in p.skills" :key="s" class="chip">{{ s }}</span></div>
      <p v-if="p.telegram" class="tg">Telegram: <a :href="`https://t.me/${p.telegram}`" target="_blank" rel="noopener">@<span translate="no">{{ p.telegram }}</span></a></p>
      <InviteForm :profile-id="p.id" />
      <h2>Зараз у командах</h2>
      <p v-if="!teams.length" class="muted">Поки ні в одній команді.</p>
      <div class="grid-3"><TeamCard v-for="t in teams" :key="t.id" :team="t" /></div>

      <h2>Портфоліо ({{ portfolio.length }})</h2>
      <p v-if="!portfolio.length" class="muted">Завершених проєктів ще немає.</p>
      <div v-for="t in portfolio" :key="t.id" class="pf">
        <div>
          <NuxtLink :to="`/teams/${t.id}`"><b><span translate="no">{{ t.title }}</span></b></NuxtLink>
          <span class="muted small"> · {{ roleIn(t.id) }} · {{ fmtDate(t.completed_at) }}</span>
          <p v-if="t.summary" class="muted small sum"><span translate="no">{{ t.summary }}</span></p>
          <div class="chips"><span v-for="s in t.stack" :key="s" class="chip">{{ s }}</span></div>
        </div>
        <a v-if="t.result_url" :href="t.result_url" target="_blank" rel="noopener" class="btn btn-ghost sm">Результат →</a>
      </div>
      <div v-if="p.id !== auth.me?.id" class="rep"><ReportButton target-type="profile" :target-id="p.id" label="Поскаржитись на профіль" /></div>
    </div>
  </div>
</template>

<style scoped>
.page { padding-top: 32px; }
.head { display: flex; gap: 16px; align-items: center; margin-bottom: 12px; }
.tg { margin-top: 12px; }
h2 { margin-top: 24px; }
.pf { display: flex; justify-content: space-between; gap: 12px; align-items: flex-start; padding: 12px 0; border-top: 1px solid var(--line); }
.sum { margin: 4px 0 6px; white-space: pre-wrap; }
.small { font-size: 13px; }
.sm { padding: 6px 12px; font-size: 14px; flex-shrink: 0; }
.rep { margin-top: 24px; text-align: right; }
</style>
