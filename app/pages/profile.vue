<script setup lang="ts">
import { ROLE_LABELS } from '~/data/mock'

const { state, getTeam, reset } = useLanka()
const p = computed(() => state.value.profile)

const statusLabel = { pending: 'На розгляді', accepted: 'Прийнято', rejected: 'Відхилено' } as const
const myTeams = computed(() => state.value.teams.filter(t => t.members.some(m => m.name === p.value.name)))
</script>

<template>
  <div class="container page">
    <div class="layout">
      <aside class="card me">
        <div class="avatar">{{ p.name[0] }}</div>
        <h2>{{ p.name }}</h2>
        <div class="muted">{{ ROLE_LABELS[p.role] }} · {{ p.course }} курс</div>
        <p>{{ p.bio }}</p>
        <div class="chips">
          <span v-for="s in p.skills" :key="s" class="chip">{{ s }}</span>
        </div>
        <button class="btn btn-ghost reset" @click="reset">Скинути демо-дані</button>
      </aside>

      <div class="main">
        <div class="card">
          <h2>Мої заявки</h2>
          <p v-if="!state.applications.length" class="muted">
            Заявок ще немає. <NuxtLink to="/teams">Знайди команду</NuxtLink> і подай заявку на відкриту роль.
          </p>
          <div v-for="a in state.applications" :key="a.teamId + a.role" class="row">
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
            Ти ще не в команді. <NuxtLink to="/teams/new">Створи свою</NuxtLink>.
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
.reset { margin-top: 20px; width: 100%; justify-content: center; font-size: 14px; }
.row { display: flex; justify-content: space-between; align-items: center; padding: 12px 0; border-top: 1px solid var(--line); gap: 8px; }
.small { font-size: 13px; }
.pending { background: #fef3c7; color: var(--warn); }
.accepted { background: #dcfce7; color: var(--ok); }
.rejected { background: #f3f4f6; color: var(--muted); }
</style>
