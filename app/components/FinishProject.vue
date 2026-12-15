<script setup lang="ts">
import type { Team } from '~/utils/types'

const props = defineProps<{ team: Team, canManage: boolean }>()
const { updateTeam } = useLanka()
const open = ref(false)
const summary = ref(props.team.summary)
const url = ref(props.team.result_url ?? '')
const busy = ref(false)
const error = ref('')

const finish = async () => {
  error.value = ''
  const link = url.value.trim()
  if (link && !/^https?:\/\//i.test(link)) { error.value = 'Посилання має починатися з http:// або https://'; return }
  busy.value = true
  try {
    await updateTeam(props.team.id, { status: 'done', summary: summary.value.trim(), result_url: link || null })
    open.value = false
  } catch (e) { error.value = (e as Error).message } finally { busy.value = false }
}
const reopen = async () => {
  if (!confirm('Повернути проєкт у роботу? Він зникне з архіву.')) return
  try { await updateTeam(props.team.id, { status: 'closed' }) } catch (e) { error.value = (e as Error).message }
}
</script>

<template>
  <div v-if="team.status === 'done'" class="card done">
    <div class="badge-row"><span class="chip donechip">✓ Проєкт завершено</span><span class="muted small">{{ fmtDate(team.completed_at) }}</span></div>
    <p v-if="team.summary" class="pre"><span translate="no">{{ team.summary }}</span></p>
    <a v-if="team.result_url" :href="team.result_url" target="_blank" rel="noopener" class="btn btn-ghost sm">Результат →</a>
    <button v-if="canManage" class="linkish" @click="reopen">Повернути в роботу</button>
    <p v-if="error" class="err">{{ error }}</p>
  </div>
  <template v-else-if="canManage">
    <button class="btn btn-ghost sm" @click="open = true">🏁 Завершити проєкт</button>
    <Teleport to="body">
      <div v-if="open" class="overlay" @click.self="open = false">
        <form class="card modal" @submit.prevent="finish">
          <h2>Завершити проєкт</h2>
          <p class="muted small">Проєкт перейде в архів і з’явиться в портфоліо всіх учасників. Набір закриється.</p>
          <div class="field"><label for="fin-s">Що вийшло</label><textarea id="fin-s" v-model="summary" rows="4" maxlength="1000" placeholder="Коротко: що зробили, що працює, яку оцінку отримали" /></div>
          <div class="field"><label for="fin-u">Посилання на результат (необов’язково)</label><input id="fin-u" v-model="url" maxlength="300" placeholder="https://github.com/… або сайт"></div>
          <p v-if="error" class="err" role="alert">{{ error }}</p>
          <div class="actions">
            <button type="button" class="btn btn-ghost" @click="open = false">Скасувати</button>
            <button class="btn btn-primary" :disabled="busy">Завершити</button>
          </div>
        </form>
      </div>
    </Teleport>
  </template>
</template>

<style scoped>
.done { background: #f0fdf4; border-color: #bbf7d0; display: flex; flex-direction: column; gap: 10px; align-items: flex-start; }
.badge-row { display: flex; gap: 10px; align-items: center; }
.donechip { background: #dcfce7; color: var(--ok); font-weight: 700; }
.pre { white-space: pre-wrap; margin: 0; }
.small { font-size: 13px; }
.sm { padding: 6px 12px; font-size: 14px; }
.linkish { background: none; border: none; color: var(--muted); font: inherit; font-size: 13px; cursor: pointer; text-decoration: underline; padding: 0; }
.overlay { position: fixed; inset: 0; background: rgba(0, 0, 0, .35); display: grid; place-items: center; padding: 20px; z-index: 70; }
.modal { width: 100%; max-width: 500px; }
.actions { display: flex; justify-content: flex-end; gap: 10px; }
.err { color: var(--red); font-weight: 600; }
</style>
