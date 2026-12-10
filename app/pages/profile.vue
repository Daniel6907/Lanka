<script setup lang="ts">
import { ROLE_LABELS } from '~/data/mock'

const { state, me, getTeam, profileOf, decide, logout } = useLanka()

const statusLabel = { pending: 'На розгляді', accepted: 'Прийнято', rejected: 'Відхилено' } as const
const myApps = computed(() => state.value.applications.filter(a => a.profileId === state.value.meId))
const myTeams = computed(() => state.value.teams.filter(t => t.members.some(m => m.profileId === state.value.meId)))
const incoming = computed(() => {
  const owned = new Set(state.value.teams.filter(t => t.ownerId === state.value.meId).map(t => t.id))
  return state.value.applications.filter(a => owned.has(a.teamId) && a.status === 'pending')
})
const busy = ref(false)
const act = async (id: number, accept: boolean) => {
  busy.value = true
  try { await decide(id, accept) } finally { busy.value = false }
}
</script>

<template>
  <div class="container page">
    <div v-if="!me" class="card">
      <h2>Ти ще не увійшов</h2>
      <NuxtLink to="/join" class="btn btn-primary">Увійти або створити профіль</NuxtLink>
    </div>

    <div v-else class="layout">
      <aside class="card me">
        <div class="avatar">{{ me.name[0] }}</div>
        <h2>{{ me.name }}</h2>
        <div class="muted">{{ ROLE_LABELS[me.role] }} · {{ me.course }} курс</div>
        <p v-if="me.bio">{{ me.bio }}</p>
        <div class="chips">
          <span v-for="s in me.skills" :key="s" class="chip">{{ s }}</span>
        </div>
        <button class="btn btn-ghost full" @click="logout">Вийти</button>
      </aside>

      <div class="main">
        <div class="card owner">
          <h2>Заявки до моїх команд ({{ incoming.length }})</h2>
          <p v-if="!incoming.length" class="muted">Нових заявок немає. Як тільки хтось подасть — побачиш тут без перезавантаження.</p>
          <div v-for="a in incoming" :key="a.id" class="row">
            <div>
              <b>{{ profileOf(a.profileId)?.name }}</b> → <span class="chip chip-role">{{ a.role }}</span>
              <div class="muted small">у <NuxtLink :to="`/teams/${a.teamId}`">{{ getTeam(a.teamId)?.title }}</NuxtLink></div>
              <div v-if="a.message" class="small">«{{ a.message }}»</div>
            </div>
            <div class="acts">
              <button class="btn btn-primary sm" :disabled="busy" @click="act(a.id, true)">Прийняти</button>
              <button class="btn btn-ghost sm" :disabled="busy" @click="act(a.id, false)">Відхилити</button>
            </div>
          </div>
        </div>

        <div class="card">
          <h2>Мої заявки</h2>
          <p v-if="!myApps.length" class="muted">
            Заявок ще немає. <NuxtLink to="/teams">Знайди команду</NuxtLink> і подай заявку на відкриту роль.
          </p>
          <div v-for="a in myApps" :key="a.id" class="row">
            <div>
              <NuxtLink :to="`/teams/${a.teamId}`"><b>{{ getTeam(a.teamId)?.title }}</b></NuxtLink>
              <div class="muted small">Роль: {{ a.role }} · {{ a.date }}</div>
            </div>
            <span class="chip" :class="a.status">{{ statusLabel[a.status] }}</span>
          </div>
        </div>

        <div class="card">
          <h2>Мої команди</h2>
          <p v-if="!myTeams.length" class="muted">
            Ти ще не в команді. <NuxtLink to="/teams/new">Створи свою</NuxtLink> або подай заявку.
          </p>
          <div class="grid-3">
            <TeamCard v-for="t in myTeams" :key="t.id" :team="t" />
          </div>
        </div>
      </div>
    </div>
  </div>
</template>

<style scoped>
.page { padding-top: 32px; }
.layout { display: grid; grid-template-columns: 300px 1fr; gap: 16px; align-items: start; }
@media (max-width: 820px) { .layout { grid-template-columns: 1fr; } }
.main { display: flex; flex-direction: column; gap: 16px; }
.avatar { width: 64px; height: 64px; border-radius: 50%; background: var(--red); color: #fff; display: grid; place-items: center; font-size: 28px; font-weight: 700; margin-bottom: 12px; }
.full { margin-top: 20px; width: 100%; justify-content: center; font-size: 14px; }
.owner { border-color: #f0b4b7; background: #fffafa; }
.row { display: flex; justify-content: space-between; align-items: center; padding: 12px 0; border-top: 1px solid var(--line); gap: 8px; }
.acts { display: flex; gap: 6px; flex-shrink: 0; }
.sm { padding: 6px 12px; font-size: 14px; }
.small { font-size: 13px; }
.pending { background: #fef3c7; color: var(--warn); }
.accepted { background: #dcfce7; color: var(--ok); }
.rejected { background: #f3f4f6; color: var(--muted); }
</style>
