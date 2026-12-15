<script setup lang="ts">
import type { Assignment } from '~/utils/types'

const sb = useSupabase()
const route = useRoute()
const list = ref<Assignment[]>([])
const code = ref((route.query.code as string) ?? '')
const error = ref('')
const busy = ref(false)
const load = async () => {
  const { data, error: e } = await sb.from('assignments').select('*').order('created_at', { ascending: false })
  if (e) error.value = humanError(e); else list.value = data as Assignment[]
}
const join = async () => {
  if (!code.value.trim()) return
  busy.value = true; error.value = ''
  const { data, error: e } = await sb.rpc('join_assignment', { code: code.value })
  busy.value = false
  if (e) { error.value = humanError(e); return }
  await navigateTo(`/assignments/${data}`)
}
onMounted(async () => { await load(); if (code.value) await join() })
</script>

<template>
  <div class="container page">
    <h1>Завдання</h1>
    <p class="muted">Завдання від викладачів з готовими командами.</p>
    <form class="card join" @submit.prevent="join">
      <label for="code">Код від викладача</label>
      <div class="row">
        <input id="code" v-model="code" maxlength="10" placeholder="Напр. 7F3A2C" class="code" autocomplete="off">
        <button class="btn btn-primary" :disabled="busy">Приєднатися</button>
      </div>
      <p v-if="error" class="err" role="alert">{{ error }}</p>
    </form>
    <div class="grid-3 mt">
      <NuxtLink v-for="a in list" :key="a.id" :to="`/assignments/${a.id}`" class="card item">
        <div class="muted small"><span translate="no">{{ a.discipline }}</span> · <span translate="no">{{ a.group_name }}</span></div>
        <h3><span translate="no">{{ a.title }}</span></h3>
        <div class="muted small">{{ a.team_count }} команд по {{ a.team_size }} · дедлайн {{ fmtDate(a.deadline) }}</div>
      </NuxtLink>
    </div>
    <p v-if="!list.length" class="muted mt">Ти ще не приєднався до жодного завдання.</p>
  </div>
</template>

<style scoped>
.page { padding-top: 32px; }
.join { max-width: 520px; margin-top: 16px; }
.row { display: flex; gap: 8px; }
.code { text-transform: uppercase; letter-spacing: 2px; font-weight: 700; }
.mt { margin-top: 20px; }
.item { text-decoration: none; display: flex; flex-direction: column; gap: 6px; }
.small { font-size: 13px; }
.err { color: var(--red); font-weight: 600; margin-top: 8px; }
</style>
