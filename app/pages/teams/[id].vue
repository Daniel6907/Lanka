<script setup lang="ts">
import { ROLE_LABELS, type Role } from '~/data/mock'

const route = useRoute()
const { me, getTeam, isMember, isOwner, myApplication, incomingFor, profileOf, apply, decide } = useLanka()
const team = computed(() => getTeam(Number(route.params.id)))

const applyingFor = ref<Role | null>(null)
const message = ref('')
const busy = ref(false)
const error = ref('')
const alertMsg = ref('')

const openApply = (r: Role) => {
  if (!me.value) { navigateTo('/join'); return }
  applyingFor.value = r; message.value = ''; error.value = ''
}
const submit = async () => {
  if (!team.value || !applyingFor.value) return
  busy.value = true
  try { await apply(team.value.id, applyingFor.value, message.value.trim()); applyingFor.value = null }
  catch (e) { error.value = (e as Error).message } finally { busy.value = false }
}
const act = async (id: number, accept: boolean) => {
  busy.value = true
  try { await decide(id, accept) } catch (e) { alertMsg.value = (e as Error).message } finally { busy.value = false }
}

const statusLabel = { pending: 'Заявка на розгляді', accepted: 'Прийнято ✓', rejected: 'Відхилено' } as const
const fmt = (d: string) => d ? new Date(d).toLocaleDateString('uk-UA', { day: 'numeric', month: 'long', year: 'numeric' }) : '—'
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
            <span v-if="team.ownerId">👑 Капітан: {{ profileOf(team.ownerId)?.name }}</span>
          </div>
        </div>

        <div v-if="isOwner(team)" class="card owner">
          <h2>Вхідні заявки ({{ incomingFor(team.id).length }})</h2>
          <p v-if="!incomingFor(team.id).length" class="muted">Поки немає нових заявок. Вони з’являться тут автоматично.</p>
          <div v-for="a in incomingFor(team.id)" :key="a.id" class="app">
            <div>
              <b>{{ profileOf(a.profileId)?.name }}</b> → <span class="chip chip-role">{{ a.role }}</span>
              <div class="muted small">{{ ROLE_LABELS[profileOf(a.profileId)?.role ?? 'QA'] }} · {{ profileOf(a.profileId)?.course }} курс</div>
              <p v-if="a.message" class="msg">«{{ a.message }}»</p>
            </div>
            <div class="acts">
              <button class="btn btn-primary sm" :disabled="busy" @click="act(a.id, true)">Прийняти</button>
              <button class="btn btn-ghost sm" :disabled="busy" @click="act(a.id, false)">Відхилити</button>
            </div>
          </div>
          <p v-if="alertMsg" class="err">{{ alertMsg }}</p>
        </div>

        <div class="card">
          <h2>Учасники ({{ team.members.length }})</h2>
          <ul class="members">
            <li v-for="m in team.members" :key="m.profileId">
              <span class="avatar">{{ m.name[0] }}</span>
              <div>
                <b>{{ m.name }}</b>
                <span v-if="m.profileId === team.ownerId" class="chip cap">капітан</span>
                <span v-if="m.profileId === me?.id" class="chip you">це ти</span>
                <div class="muted small">{{ ROLE_LABELS[m.role] }} · {{ m.course }} курс</div>
              </div>
            </li>
          </ul>
        </div>
      </div>

      <aside class="card side">
        <h2>Відкриті ролі</h2>
        <p v-if="isMember(team)" class="ok">Ти в цій команді.</p>
        <p v-if="!team.openRoles.length" class="muted">Команда вже зібрана.</p>
        <div v-for="r in team.openRoles" :key="r" class="slot">
          <div>
            <b>{{ r }}</b>
            <div v-if="ROLE_LABELS[r] !== r" class="muted small">{{ ROLE_LABELS[r] }}</div>
          </div>
          <span v-if="isOwner(team)" class="chip">шукаєте</span>
          <span v-else-if="myApplication(team.id, r)" class="chip" :class="myApplication(team.id, r)!.status">{{ statusLabel[myApplication(team.id, r)!.status] }}</span>
          <button v-else-if="!isMember(team)" class="btn btn-primary sm" @click="openApply(r)">Подати заявку</button>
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
        <p v-if="error" class="err">{{ error }}</p>
        <div class="actions">
          <button class="btn btn-ghost" @click="applyingFor = null">Скасувати</button>
          <button class="btn btn-primary" :disabled="busy" @click="submit">Надіслати</button>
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
.owner { border-color: #f0b4b7; background: #fffafa; }
.app { display: flex; justify-content: space-between; gap: 12px; padding: 12px 0; border-top: 1px solid var(--line); align-items: flex-start; }
.msg { margin: 6px 0 0; font-size: 14px; color: var(--ink); }
.acts { display: flex; gap: 6px; flex-shrink: 0; }
.members { list-style: none; padding: 0; margin: 0; display: flex; flex-direction: column; gap: 12px; }
.members li { display: flex; gap: 12px; align-items: center; }
.avatar { width: 38px; height: 38px; border-radius: 50%; background: #fde8e9; color: var(--red-dark); display: grid; place-items: center; font-weight: 700; }
.cap { background: #fef3c7; color: var(--warn); font-size: 11px; margin-left: 6px; }
.you { background: #dcfce7; color: var(--ok); font-size: 11px; margin-left: 6px; }
.side { position: sticky; top: 76px; }
.slot { display: flex; justify-content: space-between; align-items: center; padding: 12px 0; border-top: 1px solid var(--line); gap: 8px; }
.sm { padding: 6px 12px; font-size: 14px; }
.pending { background: #fef3c7; color: var(--warn); }
.accepted { background: #dcfce7; color: var(--ok); }
.rejected { background: #f3f4f6; color: var(--muted); }
.ok { padding: 10px 12px; border-radius: 8px; background: #dcfce7; color: var(--ok); font-size: 14px; }
.err { color: var(--red); font-weight: 600; }
.overlay { position: fixed; inset: 0; background: rgba(0, 0, 0, .35); display: grid; place-items: center; padding: 20px; z-index: 50; }
.modal { width: 100%; max-width: 480px; }
.actions { display: flex; justify-content: flex-end; gap: 10px; }
</style>
