<script setup lang="ts">
import type { Role } from '~/utils/types'

const props = defineProps<{ profileId: string }>()
const sb = useSupabase()
const { state } = useLanka()
const { state: auth } = useAuth()

// Teams I can invite into: I'm the captain, recruiting, has open roles, and this person isn't in it yet.
const teams = computed(() => state.value.teams.filter(t =>
  t.owner_id === auth.value.me?.id && t.status === 'recruiting' && t.open_roles.length
  && !state.value.members.some(m => m.team_id === t.id && m.profile_id === props.profileId)))
const teamId = ref<number | null>(null)
const role = ref<Role | ''>('')
watchEffect(() => { if (!teamId.value && teams.value[0]) teamId.value = teams.value[0].id })
const roles = computed(() => teams.value.find(t => t.id === teamId.value)?.open_roles ?? [])
watch(roles, r => { if (!r.includes(role.value as Role)) role.value = r[0] ?? '' }, { immediate: true })

const busy = ref(false)
const msg = ref('')
const err = ref('')
const send = async () => {
  if (!teamId.value || !role.value) return
  busy.value = true; err.value = ''; msg.value = ''
  const { error } = await sb.rpc('invite_member', { t: teamId.value, p: props.profileId, r: role.value })
  busy.value = false
  if (error) err.value = humanError(error); else msg.value = 'Запрошення надіслано.'
}
const self = computed(() => props.profileId === auth.value.me?.id)
</script>

<template>
  <div v-if="!self && teams.length" class="card invite">
    <h2>Запросити в команду</h2>
    <form class="row" @submit.prevent="send">
      <select v-model="teamId" aria-label="Команда"><option v-for="t in teams" :key="t.id" :value="t.id">{{ t.title }}</option></select>
      <select v-model="role" aria-label="Роль"><option v-for="r in roles" :key="r" :value="r">{{ r }}</option></select>
      <button class="btn btn-primary" :disabled="busy || !role">Запросити</button>
    </form>
    <p v-if="msg" class="ok" role="status">{{ msg }}</p>
    <p v-if="err" class="err" role="alert">{{ err }}</p>
  </div>
</template>

<style scoped>
.invite { margin-top: 16px; }
.row { display: flex; gap: 8px; flex-wrap: wrap; }
.row select { width: auto; min-width: 160px; }
.ok { color: var(--ok); font-weight: 600; }
.err { color: var(--red); font-weight: 600; }
</style>
