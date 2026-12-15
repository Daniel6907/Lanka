<script setup lang="ts">
const { state, membersOf, profileOf } = useLanka()
const q = ref('')
const done = computed(() => {
  const s = q.value.trim().toLowerCase()
  return state.value.teams
    .filter(t => t.status === 'done' && (!s || t.title.toLowerCase().includes(s) || t.summary.toLowerCase().includes(s) || t.stack.some(x => x.toLowerCase().includes(s))))
    .sort((a, b) => (b.completed_at ?? '').localeCompare(a.completed_at ?? ''))
})
</script>

<template>
  <div class="container page">
    <h1>Архів проєктів</h1>
    <p class="muted">Завершені проєкти студентів УКД: що зробили і хто працював.</p>
    <input v-model="q" class="search" placeholder="Пошук за назвою, підсумком або стеком" aria-label="Пошук в архіві">
    <p v-if="!done.length" class="card muted empty">Поки немає завершених проєктів.</p>
    <div class="grid-3">
      <NuxtLink v-for="t in done" :key="t.id" :to="`/teams/${t.id}`" class="card item">
        <div class="muted small">{{ t.discipline || 'Власний проєкт' }} · {{ fmtDate(t.completed_at) }}</div>
        <h3><span translate="no">{{ t.title }}</span></h3>
        <p v-if="t.summary" class="sum muted"><span translate="no">{{ t.summary }}</span></p>
        <div class="chips"><span v-for="s in t.stack" :key="s" class="chip">{{ s }}</span></div>
        <div class="ppl">
          <Avatar v-for="m in membersOf(t.id)" :key="m.profile_id" :name="profileOf(m.profile_id)?.name" :src="profileOf(m.profile_id)?.avatar_url" :size="26" />
        </div>
      </NuxtLink>
    </div>
  </div>
</template>

<style scoped>
.page { padding-top: 32px; }
.search { max-width: 420px; margin: 12px 0 20px; }
.empty { text-align: center; padding: 32px; }
.item { text-decoration: none; display: flex; flex-direction: column; gap: 8px; }
.sum { margin: 0; font-size: 14px; display: -webkit-box; -webkit-line-clamp: 3; -webkit-box-orient: vertical; overflow: hidden; }
.ppl { display: flex; gap: 2px; margin-top: auto; }
.small { font-size: 13px; }
</style>
