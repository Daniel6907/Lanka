<script setup lang="ts">
import { ROLE_LABELS, type Role } from '~/data/mock'

const route = useRoute()
const { getTeam, hasApplied, apply } = useLanka()
const team = computed(() => getTeam(Number(route.params.id)))

const applyingFor = ref<Role | null>(null)
const message = ref('')
const sent = ref<Role | null>(null)

const openApply = (r: Role) => { applyingFor.value = r; message.value = ''; sent.value = null }
const submit = () => {
  if (!team.value || !applyingFor.value) return
  apply(team.value.id, applyingFor.value, message.value.trim())
  sent.value = applyingFor.value
  applyingFor.value = null
}

const fmt = (d: string) => new Date(d).toLocaleDateString('uk-UA', { day: 'numeric', month: 'long', year: 'numeric' })
</script>

<template>
  <div class="container page">
    <NuxtLink to="/teams" class="muted back">← До всіх команд</NuxtLink>

    <div v-if="!team" class="card">
      <h2>Команду не знайдено</h2>
      <NuxtLink to="/teams" class="btn btn-primary">До списку</NuxtLink>
    </div>

    <div v-else class="layout">
      <div class="main">
        <div class="card">
          <div class="muted small">{{ team.discipline }}</div>
          <h1>{{ team.title }}</h1>
          <p>{{ team.description }}</p>
          <div class="chips">
            <span v-for="s in team.stack" :key="s" class="chip">{{ s }}</span>
          </div>
          <div class="meta muted small">
            <span>📅 Дедлайн: {{ fmt(team.deadline) }}</span>
            <span>🕒 Створено: {{ fmt(team.createdAt) }}</span>
          </div>
        </div>

        <div class="card">
          <h2>Учасники ({{ team.members.length }})</h2>
          <ul class="members">
            <li v-for="m in team.members" :key="m.name">
              <span class="avatar">{{ m.name[0] }}</span>
              <div>
                <b>{{ m.name }}</b>
                <div class="muted small">{{ ROLE_LABELS[m.role] }} · {{ m.course }} курс</div>
              </div>
            </li>
          </ul>
        </div>
      </div>

      <aside class="card side">
        <h2>Відкриті ролі</h2>
        <p v-if="!team.openRoles.length" class="muted">Команда вже зібрана.</p>
        <div v-for="r in team.openRoles" :key="r" class="slot">
          <div>
            <b>{{ r }}</b>
            <div v-if="ROLE_LABELS[r] !== r" class="muted small">{{ ROLE_LABELS[r] }}</div>
          </div>
          <span v-if="hasApplied(team.id, r)" class="chip status">Заявку надіслано</span>
          <button v-else class="btn btn-primary sm" @click="openApply(r)">Подати заявку</button>
        </div>
        <div v-if="sent" class="ok">
          ✓ Заявку на роль <b>{{ sent }}</b> надіслано. Статус — у <NuxtLink to="/profile">профілі</NuxtLink>.
        </div>
      </aside>
    </div>

    <div v-if="applyingFor && team" class="overlay" @click.self="applyingFor = null">
      <div class="card modal">
        <h2>Заявка: {{ applyingFor }}</h2>
        <p class="muted small">{{ team.title }}</p>
        <div class="field">
          <label for="msg">Чому ти підходиш на цю роль?</label>
          <textarea id="msg" v-model="message" rows="4" placeholder="Коротко про досвід, стек і скільки часу готовий приділяти…" />
        </div>
        <div class="actions">
          <button class="btn btn-ghost" @click="applyingFor = null">Скасувати</button>
          <button class="btn btn-primary" @click="submit">Надіслати</button>
        </div>
      </div>
    </div>
  </div>
</template>

<style scoped>
.page { padding-top: 24px; }
.back { display: inline-block; margin-bottom: 16px; text-decoration: none; }
.layout { display: grid; grid-template-columns: 1fr 320px; gap: 16px; align-items: start; }
@media (max-width: 820px) { .layout { grid-template-columns: 1fr; } }
.main { display: flex; flex-direction: column; gap: 16px; }
.small { font-size: 13px; }
.meta { display: flex; gap: 20px; margin-top: 14px; flex-wrap: wrap; }
.members { list-style: none; padding: 0; margin: 0; display: flex; flex-direction: column; gap: 12px; }
.members li { display: flex; gap: 12px; align-items: center; }
.avatar { width: 38px; height: 38px; border-radius: 50%; background: #fde8e9; color: var(--red-dark); display: grid; place-items: center; font-weight: 700; }
.side { position: sticky; top: 76px; }
.slot { display: flex; justify-content: space-between; align-items: center; padding: 12px 0; border-top: 1px solid var(--line); gap: 8px; }
.sm { padding: 6px 12px; font-size: 14px; }
.status { background: #fef3c7; color: var(--warn); }
.ok { margin-top: 12px; padding: 10px 12px; border-radius: 8px; background: #dcfce7; color: var(--ok); font-size: 14px; }
.overlay { position: fixed; inset: 0; background: rgba(0, 0, 0, .35); display: grid; place-items: center; padding: 20px; z-index: 50; }
.modal { width: 100%; max-width: 480px; }
.actions { display: flex; justify-content: flex-end; gap: 10px; }
</style>
