<script setup lang="ts">
import type { Team } from '~/utils/types'
const props = defineProps<{ team: Team }>()
const { membersOf } = useLanka()
const count = computed(() => membersOf(props.team.id).length)
</script>

<template>
  <NuxtLink :to="`/teams/${team.id}`" class="card team">
    <div class="muted small">{{ team.discipline || 'Власний проєкт' }}<span v-if="team.assignment_id"> · завдання викладача</span></div>
    <h3><span translate="no">{{ team.title }}</span></h3>
    <p v-if="team.description" class="desc muted"><span translate="no">{{ team.description }}</span></p>
    <div class="chips"><span v-for="s in team.stack" :key="s" class="chip">{{ s }}</span></div>
    <div class="foot">
      <div>
        <div class="small muted">{{ team.status === 'done' ? '✓ Завершено' : team.status === 'closed' ? 'Набір закрито' : 'Шукають:' }}</div>
        <div v-if="team.status === 'recruiting'" class="chips">
          <span v-for="r in team.open_roles" :key="r" class="chip chip-role">{{ r }}</span>
          <span v-if="!team.open_roles.length" class="chip">Команда зібрана</span>
        </div>
      </div>
      <div class="small muted members">👥 {{ count }}<span v-if="team.max_size">/{{ team.max_size }}</span></div>
    </div>
  </NuxtLink>
</template>

<style scoped>
.team { display: flex; flex-direction: column; gap: 10px; text-decoration: none; transition: border-color .15s, box-shadow .15s; }
.team:hover { border-color: #f0b4b7; box-shadow: 0 6px 20px rgba(179, 38, 46, .08); }
.small { font-size: 13px; }
.desc { margin: 0; font-size: 14px; display: -webkit-box; -webkit-line-clamp: 3; -webkit-box-orient: vertical; overflow: hidden; }
.foot { display: flex; justify-content: space-between; align-items: flex-end; margin-top: auto; padding-top: 10px; border-top: 1px dashed var(--line); gap: 8px; }
.members { white-space: nowrap; }
</style>
