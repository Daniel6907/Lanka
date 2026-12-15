<script setup lang="ts">
import type { ReportReason, ReportTarget } from '~/utils/types'

const props = withDefaults(defineProps<{ targetType: ReportTarget, targetId: string | number, label?: string, compact?: boolean }>(), { label: 'Поскаржитись', compact: false })
const sb = useSupabase()
const open = ref(false)
const reason = ref<ReportReason>('spam')
const details = ref('')
const busy = ref(false)
const done = ref(false)
const error = ref('')

const send = async () => {
  busy.value = true; error.value = ''
  const { error: e } = await sb.from('reports').insert({
    target_type: props.targetType, target_id: String(props.targetId), reason: reason.value, details: details.value.trim(),
  })
  busy.value = false
  if (e) error.value = humanError(e); else { done.value = true; setTimeout(() => { open.value = false; done.value = false; details.value = '' }, 1500) }
}
</script>

<template>
  <button class="rep" :class="{ compact }" :title="label" :aria-label="label" @click="open = true">⚑<span v-if="!compact"> {{ label }}</span></button>
  <Teleport to="body">
    <div v-if="open" class="overlay" @click.self="open = false">
      <form class="card modal" @submit.prevent="send">
        <h2>Скарга</h2>
        <p class="muted small">Адміністратор розгляне її і, якщо треба, прибере вміст. Автор не побачить, хто поскаржився.</p>
        <fieldset class="reasons">
          <legend class="lbl">Що не так?</legend>
          <label v-for="(text, key) in REPORT_REASONS" :key="key" class="opt"><input v-model="reason" type="radio" :value="key"> {{ text }}</label>
        </fieldset>
        <div class="field"><label for="rep-d">Подробиці (необов’язково)</label><textarea id="rep-d" v-model="details" rows="3" maxlength="1000" /></div>
        <p v-if="done" class="ok" role="status">Дякуємо, скаргу надіслано.</p>
        <p v-if="error" class="err" role="alert">{{ error }}</p>
        <div class="actions">
          <button type="button" class="btn btn-ghost" @click="open = false">Скасувати</button>
          <button class="btn btn-primary" :disabled="busy || done">Надіслати</button>
        </div>
      </form>
    </div>
  </Teleport>
</template>

<style scoped>
.rep { background: none; border: none; color: var(--muted); font: inherit; font-size: 13px; cursor: pointer; padding: 0; }
.rep:hover { color: var(--red); }
.rep.compact { font-size: 12px; }
.overlay { position: fixed; inset: 0; background: rgba(0, 0, 0, .35); display: grid; place-items: center; padding: 20px; z-index: 70; }
.modal { width: 100%; max-width: 460px; }
.small { font-size: 13px; }
.reasons { border: none; padding: 0; margin: 0 0 12px; display: flex; flex-direction: column; gap: 6px; }
.lbl { font-weight: 600; font-size: 14px; margin-bottom: 4px; }
.opt { display: flex; gap: 8px; align-items: center; font-weight: 500; margin: 0; }
.opt input { width: auto; }
.actions { display: flex; justify-content: flex-end; gap: 10px; }
.ok { color: var(--ok); font-weight: 600; }
.err { color: var(--red); font-weight: 600; }
</style>
