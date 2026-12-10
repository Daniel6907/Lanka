<script setup lang="ts">
import type { Team } from '~/data/mock'
defineProps<{ team: Team }>()
</script>

<template>
  <NuxtLink :to="`/teams/${team.id}`" class="card team">
    <div class="muted small">{{ team.discipline }}</div>
    <h3>{{ team.title }}</h3>
    <p class="desc muted">{{ team.description }}</p>
    <div class="chips">
      <span v-for="s in team.stack" :key="s" class="chip">{{ s }}</span>
    </div>
    <div class="foot">
      <div>
        <div class="small muted">Шукають:</div>
        <div class="chips">
          <span v-for="r in team.openRoles" :key="r" class="chip chip-role">{{ r }}</span>
          <span v-if="!team.openRoles.length" class="chip">Команда зібрана</span>
        </div>
      </div>
      <div class="small muted members">👥 {{ team.members.length }}</div>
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
