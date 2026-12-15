<script setup lang="ts">
const { state: auth, deleteAccount } = useAuth()
const { state, myTeams, getTeam, withdraw } = useLanka()
const me = computed(() => auth.value.me)

const myApps = computed(() => state.value.applications.filter(a => a.profile_id === me.value?.id))
const statusLabel = { pending: 'На розгляді', accepted: 'Прийнято', rejected: 'Відхилено', withdrawn: 'Відкликано' } as const

const confirmText = ref('')
const delBusy = ref(false)
const delError = ref('')
const doDelete = async () => {
  delBusy.value = true; delError.value = ''
  try { await deleteAccount(); await navigateTo('/') } catch (e) { delError.value = (e as Error).message } finally { delBusy.value = false }
}
const err = ref('')
const inv = useInvites()
const myInvites = computed(() => inv.list.value.filter(i => i.profile_id === me.value?.id && i.status === 'pending'))
const doWithdraw = async (id: number) => { try { await withdraw(id) } catch (e) { err.value = (e as Error).message } }
</script>

<template>
  <div v-if="me" class="container page">
    <div class="layout">
      <div class="card">
        <div class="head">
          <Avatar :name="me.name" :src="me.avatar_url" :size="56" />
          <div>
            <h1>Мій профіль</h1>
            <div class="muted small"><span translate="no">{{ me.email }}</span> · {{ APP_ROLE_LABELS[me.app_role] }}</div>
          </div>
        </div>
        <ProfileForm :profile="me" submit-label="Зберегти" />
      </div>

      <div class="side">
        <div v-if="myInvites.length" class="card owner">
          <h2>Запрошення ({{ myInvites.length }})</h2>
          <div v-for="i in myInvites" :key="i.id" class="row">
            <div>
              <NuxtLink :to="`/teams/${i.team_id}`"><b>{{ getTeam(i.team_id)?.title ?? 'Команда' }}</b></NuxtLink>
              <div class="muted small">Роль: {{ i.role }}<span v-if="i.invited_by"> · від <span translate="no">{{ useLanka().profileOf(i.invited_by)?.name }}</span></span></div>
            </div>
            <div class="acts">
              <button class="btn btn-primary sm" @click="inv.respond(i.id, true)">Прийняти</button>
              <button class="linkish" @click="inv.respond(i.id, false)">Відхилити</button>
            </div>
          </div>
          <p v-if="inv.error.value" class="err">{{ inv.error.value }}</p>
        </div>

        <div class="card">
          <h2>Мої заявки</h2>
          <p v-if="!myApps.length" class="muted">Заявок ще немає.</p>
          <div v-for="a in myApps" :key="a.id" class="row">
            <div>
              <NuxtLink :to="`/teams/${a.team_id}`"><b>{{ getTeam(a.team_id)?.title ?? 'Команда' }}</b></NuxtLink>
              <div class="muted small">{{ a.role }} · {{ fmtDate(a.created_at) }}</div>
            </div>
            <div class="acts">
              <span class="chip" :class="a.status">{{ statusLabel[a.status] }}</span>
              <button v-if="a.status === 'pending'" class="linkish" @click="doWithdraw(a.id)">Відкликати</button>
            </div>
          </div>
          <p v-if="err" class="err">{{ err }}</p>
        </div>

        <div class="card">
          <h2>Мої команди</h2>
          <p v-if="!myTeams.length" class="muted">Ти ще не в команді. <NuxtLink to="/teams">Знайди</NuxtLink> або <NuxtLink to="/teams/new">створи свою</NuxtLink>.</p>
          <NuxtLink v-for="t in myTeams" :key="t.id" :to="`/teams/${t.id}`" class="row link"><b><span translate="no">{{ t.title }}</span></b><span class="muted small">→</span></NuxtLink>
        </div>

        <details class="card danger">
          <summary>Видалити акаунт</summary>
          <p class="small">Буде видалено профіль, заявки, участь у командах і твої повідомлення. Цю дію не можна скасувати.</p>
          <label for="del-confirm" class="small">Щоб підтвердити, введи <b>видалити</b></label>
          <input id="del-confirm" v-model="confirmText">
          <button class="btn btn-danger" :disabled="confirmText.trim().toLowerCase() !== 'видалити' || delBusy" @click="doDelete">Видалити назавжди</button>
          <p v-if="delError" class="err">{{ delError }}</p>
        </details>
      </div>
    </div>
  </div>
</template>

<style scoped>
.page { padding-top: 32px; }
.layout { display: grid; grid-template-columns: 1.3fr 1fr; gap: 16px; align-items: start; }
@media (max-width: 860px) { .layout { grid-template-columns: 1fr; } }
.side { display: flex; flex-direction: column; gap: 16px; }
.head { display: flex; gap: 14px; align-items: center; margin-bottom: 16px; }
.row { display: flex; justify-content: space-between; align-items: center; padding: 10px 0; border-top: 1px solid var(--line); gap: 8px; }
.link { text-decoration: none; }
.acts { display: flex; gap: 8px; align-items: center; }
.small { font-size: 13px; }
.linkish { background: none; border: none; color: var(--muted); font: inherit; font-size: 13px; cursor: pointer; text-decoration: underline; }
.pending { background: #fef3c7; color: var(--warn); }
.accepted { background: #dcfce7; color: var(--ok); }
.rejected, .withdrawn { background: #f3f4f6; color: var(--muted); }
.owner { border-color: #f0b4b7; background: #fffafa; }
.sm { padding: 6px 12px; font-size: 14px; }
.danger summary { cursor: pointer; font-weight: 600; color: var(--red); }
.danger input { margin: 6px 0 10px; }
.err { color: var(--red); font-weight: 600; }
</style>
