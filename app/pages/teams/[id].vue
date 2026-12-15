<script setup lang="ts">
import type { Role } from '~/utils/types'

const route = useRoute()
const teamId = Number(route.params.id)
const lanka = useLanka()
const { state, getTeam, membersOf, isMember, profileOf, myApplication, pendingFor } = lanka
const { state: auth, isAdmin } = useAuth()
const room = useTeamRoom(teamId)
room.onChange('teams', lanka.reload)
room.onChange('members', lanka.reload)
room.onChange('applications', lanka.reload)

const team = computed(() => getTeam(teamId))
const members = computed(() => membersOf(teamId))
const me = computed(() => auth.value.me)
const member = computed(() => isMember(teamId))
const captain = computed(() => !!team.value && team.value.owner_id === me.value?.id)
const teacher = ref(false)
watchEffect(async () => {
  const aId = team.value?.assignment_id
  if (!aId || !me.value) { teacher.value = false; return }
  const { data } = await useSupabase().from('assignments').select('teacher_id').eq('id', aId).maybeSingle()
  teacher.value = data?.teacher_id === me.value.id
})
const canManage = computed(() => captain.value || teacher.value || isAdmin.value)
const insider = computed(() => member.value || teacher.value || isAdmin.value)
const inAssignment = ref(false)
watchEffect(async () => {
  const aId = team.value?.assignment_id
  if (!aId || !me.value) return
  const { data } = await useSupabase().from('assignment_students').select('profile_id').eq('assignment_id', aId).eq('profile_id', me.value.id).maybeSingle()
  inAssignment.value = !!data
})

const tab = ref<'overview' | 'tasks' | 'chat'>((route.query.tab as 'tasks' | 'chat') || 'overview')
watch(tab, t => navigateTo({ query: { ...route.query, tab: t === 'overview' ? undefined : t } }, { replace: true }))

const busy = ref(false)
const error = ref('')
const act = async (fn: () => Promise<unknown>) => {
  busy.value = true; error.value = ''
  try { await fn() } catch (e) { error.value = (e as Error).message } finally { busy.value = false }
}

const applyingFor = ref<Role | null>(null)
const message = ref('')
const submitApply = () => act(async () => {
  await lanka.apply(teamId, applyingFor.value!, message.value.trim())
  applyingFor.value = null; message.value = ''
})
const join = (r: Role) => act(() => lanka.joinTeamRole(teamId, r))
const leave = () => { if (confirm('Вийти з команди?')) act(() => lanka.leave(teamId)) }
const removeMember = (p: string, name: string) => { if (confirm(`Видалити ${name} з команди?`)) act(() => lanka.removeMember(teamId, p)) }
const makeCaptain = (p: string, name: string) => { if (confirm(`Зробити ${name} капітаном?`)) act(() => lanka.transferCaptain(teamId, p)) }
const deleteTeam = () => {
  if (!confirm('Видалити команду разом із задачами й чатом? Це не можна скасувати.')) return
  act(async () => { await lanka.deleteTeam(teamId); await navigateTo('/teams') })
}
const statusLabel = { pending: 'Заявка на розгляді', accepted: 'Прийнято ✓', rejected: 'Відхилено', withdrawn: 'Відкликано' } as const
const inv = useInvites()
const sentInvites = computed(() => inv.list.value.filter(i => i.team_id === teamId && i.status === 'pending'))
const others = computed(() => room.people.value.filter(p => p.id !== me.value?.id))
</script>

<template>
  <div class="container page">
    <NuxtLink to="/teams" class="muted back">← До всіх команд</NuxtLink>

    <div v-if="!state.ready" class="muted">Завантаження…</div>
    <div v-else-if="!team" class="card"><h2>Команду не знайдено</h2><p class="muted">Можливо, її видалили або вона належить до завдання, до якого ти не приєднався.</p></div>

    <template v-else>
      <div class="titlebar">
        <h1 class="ttl"><span translate="no">{{ team.title }}</span></h1>
        <div v-if="others.length" class="presence" :title="others.map(p => p.name).join(', ')">
          <Avatar v-for="p in others.slice(0, 5)" :key="p.id" :name="p.name" :src="p.avatar" :size="28" />
          <span class="muted small">{{ others.length === 1 ? `${others[0]?.name} тут` : `ще ${others.length} тут` }}</span>
        </div>
      </div>

      <div v-if="insider" class="tabs" role="tablist">
        <button role="tab" :aria-selected="tab === 'overview'" :class="{ on: tab === 'overview' }" @click="tab = 'overview'">Огляд</button>
        <button role="tab" :aria-selected="tab === 'tasks'" :class="{ on: tab === 'tasks' }" @click="tab = 'tasks'">Задачі</button>
        <button role="tab" :aria-selected="tab === 'chat'" :class="{ on: tab === 'chat' }" @click="tab = 'chat'">Чат</button>
      </div>

      <p v-if="error" class="card err" role="alert">{{ error }}</p>

      <TaskBoard v-if="insider && tab === 'tasks'" :team-id="teamId" :members="members" :on-change="room.onChange" />
      <TeamChat v-else-if="insider && tab === 'chat'" :team-id="teamId" :team-title="team.title" :on-change="room.onChange" />

      <div v-else class="layout">
        <div class="main">
 <FinishProject v-if="team.status === 'done' || canManage" :team="team" :can-manage="canManage" />
          <TeamOverview :team="team" :can-edit="insider" :can-manage="canManage" :people="room.people.value" @editing="room.setEditing" />

          <div v-if="canManage && pendingFor(teamId).length" class="card owner">
            <h2>Вхідні заявки ({{ pendingFor(teamId).length }})</h2>
            <div v-for="a in pendingFor(teamId)" :key="a.id" class="app">
              <div>
                <NuxtLink :to="`/u/${a.profile_id}`"><b><span translate="no">{{ profileOf(a.profile_id)?.name }}</span></b></NuxtLink> → <span class="chip chip-role">{{ a.role }}</span>
                <div class="muted small">{{ ROLE_LABELS[profileOf(a.profile_id)?.team_role ?? 'QA'] }}<span v-if="profileOf(a.profile_id)?.course"> · {{ profileOf(a.profile_id)?.course }} курс</span></div>
                <p v-if="a.message" class="msg">«{{ a.message }}»</p>
              </div>
              <div class="acts">
                <button class="btn btn-primary sm" :disabled="busy" @click="act(() => lanka.decide(a.id, true))">Прийняти</button>
                <button class="btn btn-ghost sm" :disabled="busy" @click="act(() => lanka.decide(a.id, false))">Відхилити</button>
              </div>
            </div>
          </div>

          <div v-if="canManage && sentInvites.length" class="card">
            <h2>Надіслані запрошення ({{ sentInvites.length }})</h2>
            <div v-for="i in sentInvites" :key="i.id" class="app">
              <div><NuxtLink :to="`/u/${i.profile_id}`"><b><span translate="no">{{ profileOf(i.profile_id)?.name }}</span></b></NuxtLink> → <span class="chip chip-role">{{ i.role }}</span></div>
              <button class="linkish" @click="inv.cancel(i.id)">Скасувати</button>
            </div>
          </div>

          <div class="card">
            <h2>Учасники ({{ members.length }}<span v-if="team.max_size">/{{ team.max_size }}</span>)</h2>
            <ul class="members">
              <li v-for="m in members" :key="m.profile_id">
                <Avatar :name="profileOf(m.profile_id)?.name" :src="profileOf(m.profile_id)?.avatar_url" />
                <div class="grow">
                  <NuxtLink :to="`/u/${m.profile_id}`"><b><span translate="no">{{ profileOf(m.profile_id)?.name }}</span></b></NuxtLink>
                  <span v-if="m.profile_id === team.owner_id" class="chip cap">капітан</span>
                  <span v-if="m.profile_id === me?.id" class="chip you">це ти</span>
                  <div class="muted small">{{ ROLE_LABELS[m.role] }}<span v-if="profileOf(m.profile_id)?.telegram"> · <a :href="`https://t.me/${profileOf(m.profile_id)?.telegram}`" target="_blank" rel="noopener">Telegram</a></span></div>
                </div>
                <div v-if="canManage && m.profile_id !== me?.id" class="acts">
                  <button v-if="m.profile_id !== team.owner_id" class="linkish" @click="makeCaptain(m.profile_id, profileOf(m.profile_id)?.name ?? '')">Зробити капітаном</button>
                  <button class="linkish danger" @click="removeMember(m.profile_id, profileOf(m.profile_id)?.name ?? '')">Видалити</button>
                </div>
              </li>
            </ul>
            <p v-if="!members.length" class="muted">Поки нікого. Займи роль першим — станеш капітаном.</p>
            <p v-if="canManage && team.open_roles.length" class="muted small">Щоб запросити людину, відкрий її профіль на сторінці <NuxtLink to="/people">Люди</NuxtLink>.</p>
          </div>
        </div>

        <aside class="card side">
          <h2>Відкриті ролі</h2>
          <p v-if="member" class="ok">Ти в цій команді.</p>
          <p v-if="team.status === 'done'" class="muted">Проєкт завершено.</p>
          <p v-else-if="team.status === 'closed'" class="muted">Набір закрито.</p>
          <p v-else-if="!team.open_roles.length" class="muted">Усі ролі зайняті.</p>
          <template v-if="team.status === 'recruiting'">
            <div v-for="r in team.open_roles" :key="r" class="slot">
              <div><b>{{ r }}</b><div v-if="ROLE_LABELS[r] !== r" class="muted small">{{ ROLE_LABELS[r] }}</div></div>
              <template v-if="!member && !canManage">
                <template v-if="team.assignment_id">
                  <button v-if="inAssignment" class="btn btn-primary sm" :disabled="busy" @click="join(r)">Зайняти</button>
                  <NuxtLink v-else to="/assignments" class="muted small">Потрібен код завдання</NuxtLink>
                </template>
                <span v-else-if="myApplication(teamId, r)" class="chip pending">{{ statusLabel[myApplication(teamId, r)!.status] }}</span>
                <button v-else class="btn btn-primary sm" @click="applyingFor = r">Подати заявку</button>
              </template>
            </div>
          </template>
          <div class="side-acts">
            <button v-if="member" class="btn btn-ghost sm" :disabled="busy" @click="leave">Вийти з команди</button>
            <button v-if="canManage" class="btn btn-ghost sm danger" :disabled="busy" @click="deleteTeam">Видалити команду</button>
            <ReportButton v-if="!canManage && !member" target-type="team" :target-id="team.id" label="Поскаржитись на команду" />
          </div>
        </aside>
      </div>

      <div v-if="applyingFor" class="overlay" @click.self="applyingFor = null">
        <form class="card modal" @submit.prevent="submitApply">
          <h2>Заявка: {{ applyingFor }}</h2>
          <p class="muted small"><span translate="no">{{ team.title }}</span></p>
          <div class="field">
            <label for="msg">Чому ти підходиш на цю роль?</label>
            <textarea id="msg" v-model="message" rows="4" maxlength="500" placeholder="Досвід, стек, скільки часу готовий приділяти…" />
          </div>
          <div class="actions">
            <button type="button" class="btn btn-ghost" @click="applyingFor = null">Скасувати</button>
            <button class="btn btn-primary" :disabled="busy">Надіслати</button>
          </div>
        </form>
      </div>
    </template>
  </div>
</template>

<style scoped>
.page { padding-top: 24px; }
.back { display: inline-block; margin-bottom: 12px; text-decoration: none; }
.titlebar { display: flex; justify-content: space-between; align-items: center; gap: 12px; flex-wrap: wrap; margin-bottom: 12px; }
.ttl { font-size: 26px; margin: 0; }
.presence { display: flex; align-items: center; gap: 4px; }
.tabs { display: flex; gap: 4px; margin-bottom: 16px; border-bottom: 1px solid var(--line); }
.tabs button { background: none; border: none; padding: 10px 16px; font: inherit; font-weight: 600; color: var(--muted); cursor: pointer; border-bottom: 2px solid transparent; }
.tabs button.on { color: var(--red); border-color: var(--red); }
.layout { display: grid; grid-template-columns: 1fr 320px; gap: 16px; align-items: start; }
@media (max-width: 860px) { .layout { grid-template-columns: 1fr; } }
.main { display: flex; flex-direction: column; gap: 16px; }
.small { font-size: 13px; }
.owner { border-color: #f0b4b7; background: #fffafa; }
.app { display: flex; justify-content: space-between; gap: 12px; padding: 12px 0; border-top: 1px solid var(--line); align-items: flex-start; }
.msg { margin: 6px 0 0; font-size: 14px; }
.acts { display: flex; gap: 8px; flex-shrink: 0; align-items: center; flex-wrap: wrap; }
.members { list-style: none; padding: 0; margin: 0; display: flex; flex-direction: column; gap: 12px; }
.members li { display: flex; gap: 12px; align-items: center; }
.grow { flex: 1; }
.cap { background: #fef3c7; color: var(--warn); font-size: 11px; margin-left: 6px; }
.you { background: #dcfce7; color: var(--ok); font-size: 11px; margin-left: 6px; }
.side { position: sticky; top: 76px; }
.slot { display: flex; justify-content: space-between; align-items: center; padding: 12px 0; border-top: 1px solid var(--line); gap: 8px; }
.side-acts { display: flex; flex-direction: column; gap: 8px; margin-top: 16px; }
.sm { padding: 6px 12px; font-size: 14px; }
.pending { background: #fef3c7; color: var(--warn); }
.ok { padding: 10px 12px; border-radius: 8px; background: #dcfce7; color: var(--ok); font-size: 14px; }
.err { color: var(--red); font-weight: 600; margin-bottom: 12px; }
.linkish { background: none; border: none; color: var(--muted); font: inherit; font-size: 13px; cursor: pointer; text-decoration: underline; }
.danger { color: var(--red); }
.overlay { position: fixed; inset: 0; background: rgba(0, 0, 0, .35); display: grid; place-items: center; padding: 20px; z-index: 50; }
.modal { width: 100%; max-width: 480px; }
.actions { display: flex; justify-content: flex-end; gap: 10px; }
</style>
