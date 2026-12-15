<script setup lang="ts">
import type { Role, Team } from '~/utils/types'
import type { PresenceUser } from '~/composables/useTeamRoom'

const props = defineProps<{ team: Team, canEdit: boolean, canManage: boolean, people: PresenceUser[] }>()
const emit = defineEmits<{ editing: [field: string | null] }>()
const { updateTeam } = useLanka()
const { state: auth } = useAuth()

type Field = 'title' | 'description' | 'discipline' | 'stack' | 'deadline'
const draft = reactive<Record<Field, string>>({ title: '', description: '', discipline: '', stack: '', deadline: '' })
const focused = ref<Field | null>(null)
const saving = ref(false)
const savedAt = ref<string | null>(null)
const error = ref('')

const fromTeam = (t: Team, f: Field) =>
  f === 'stack' ? t.stack.join(', ') : f === 'deadline' ? (t.deadline ?? '') : (t[f] ?? '')

// Incoming realtime changes replace every field except the one being typed in right now.
watch(() => props.team, (t) => {
  for (const f of Object.keys(draft) as Field[]) if (focused.value !== f) draft[f] = fromTeam(t, f)
}, { immediate: true, deep: true })

let timer: ReturnType<typeof setTimeout> | null = null
const queue = (f: Field) => {
  if (timer) clearTimeout(timer)
  timer = setTimeout(() => save(f), 600)
}
const save = async (f: Field) => {
  const v = draft[f]
  if (v === fromTeam(props.team, f)) return
  if (f === 'title' && v.trim().length < 2) return
  saving.value = true; error.value = ''
  const patch: Partial<Team> = f === 'stack' ? { stack: v.split(',').map(s => s.trim()).filter(Boolean) }
    : f === 'deadline' ? { deadline: v || null } : { [f]: v }
  try { await updateTeam(props.team.id, patch); savedAt.value = fmtTime(new Date().toISOString()) }
  catch (e) { error.value = (e as Error).message } finally { saving.value = false }
}
const focus = (f: Field) => { focused.value = f; emit('editing', f) }
const blur = (f: Field) => { focused.value = null; emit('editing', null); if (timer) clearTimeout(timer); save(f) }

const editorOf = (f: Field) => props.people.find(p => p.editing === f && p.id !== auth.value.me?.id)

const toggleRole = async (r: Role) => {
  const roles = props.team.open_roles.includes(r) ? props.team.open_roles.filter(x => x !== r) : [...props.team.open_roles, r]
  try { await updateTeam(props.team.id, { open_roles: roles }) } catch (e) { error.value = (e as Error).message }
}
const toggleStatus = async () => {
  try { await updateTeam(props.team.id, { status: props.team.status === 'closed' ? 'recruiting' : 'closed' }) }
  catch (e) { error.value = (e as Error).message }
}
</script>

<template>
  <div class="card ov">
    <div class="top">
      <div class="muted small">{{ team.discipline || 'Власний проєкт' }}</div>
      <div class="status muted small" aria-live="polite">
        <span v-if="saving">Зберігаю…</span><span v-else-if="savedAt">Збережено о {{ savedAt }}</span>
      </div>
    </div>

    <template v-if="canEdit">
      <div class="field">
        <label for="ov-title">Назва <span v-if="editorOf('title')" class="who">✎ {{ editorOf('title')!.name }}</span></label>
        <input id="ov-title" v-model="draft.title" class="title-in" maxlength="120" @focus="focus('title')" @blur="blur('title')" @input="queue('title')">
      </div>
      <div class="field">
        <label for="ov-desc">Опис і MVP <span v-if="editorOf('description')" class="who">✎ {{ editorOf('description')!.name }}</span></label>
        <textarea id="ov-desc" v-model="draft.description" rows="5" maxlength="2000" @focus="focus('description')" @blur="blur('description')" @input="queue('description')" />
      </div>
      <div class="three">
        <div class="field">
          <label for="ov-disc">Дисципліна <span v-if="editorOf('discipline')" class="who">✎</span></label>
          <input id="ov-disc" v-model="draft.discipline" maxlength="120" @focus="focus('discipline')" @blur="blur('discipline')" @input="queue('discipline')">
        </div>
        <div class="field">
          <label for="ov-stack">Стек <span v-if="editorOf('stack')" class="who">✎</span></label>
          <input id="ov-stack" v-model="draft.stack" @focus="focus('stack')" @blur="blur('stack')" @input="queue('stack')">
        </div>
        <div class="field">
          <label for="ov-dl">Дедлайн</label>
          <input id="ov-dl" v-model="draft.deadline" type="date" @focus="focus('deadline')" @blur="blur('deadline')" @change="save('deadline')">
        </div>
      </div>
      <p class="muted small">Зміни бачать усі учасники одразу, без перезавантаження.</p>
    </template>
    <template v-else>
      <p class="pre"><span translate="no">{{ team.description }}</span></p>
      <div class="chips"><span v-for="s in team.stack" :key="s" class="chip">{{ s }}</span></div>
      <p class="muted small">📅 Дедлайн: {{ fmtDate(team.deadline) }}</p>
    </template>

    <div v-if="canManage && team.status !== 'done'" class="manage">
      <div class="label">Відкриті ролі (натисни, щоб відкрити або закрити)</div>
      <div class="chips">
        <button v-for="r in ROLES" :key="r" class="chip pick" :class="{ 'chip-on': team.open_roles.includes(r) }" :aria-pressed="team.open_roles.includes(r)" @click="toggleRole(r)">{{ r }}</button>
      </div>
      <button class="btn btn-ghost sm" @click="toggleStatus">{{ team.status === 'closed' ? 'Відновити набір' : 'Закрити набір' }}</button>
    </div>
    <p v-if="error" class="err" role="alert">{{ error }}</p>
  </div>
</template>

<style scoped>
.ov { display: flex; flex-direction: column; gap: 4px; }
.top { display: flex; justify-content: space-between; }
.small { font-size: 13px; }
.title-in { font-size: 22px; font-weight: 700; }
.three { display: grid; grid-template-columns: 1fr 1fr 1fr; gap: 12px; }
@media (max-width: 700px) { .three { grid-template-columns: 1fr; } }
.who { font-weight: 500; color: var(--ok); font-size: 12px; margin-left: 6px; }
.pre { white-space: pre-wrap; }
.manage { border-top: 1px solid var(--line); padding-top: 14px; margin-top: 8px; display: flex; flex-direction: column; gap: 10px; align-items: flex-start; }
.label { font-size: 13px; color: var(--muted); }
.pick { border: none; cursor: pointer; font: inherit; font-size: 13px; }
.sm { padding: 6px 12px; font-size: 14px; }
.err { color: var(--red); font-weight: 600; }
</style>
