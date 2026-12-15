<script setup lang="ts">
import type { Member, Task } from '~/utils/types'

const props = defineProps<{ teamId: number, members: Member[], onChange: (t: string, fn: () => void) => void }>()
const sb = useSupabase()
const { profileOf } = useLanka()
const { state: auth } = useAuth()

const tasks = ref<Task[]>([])
const newTitle = ref('')
const error = ref('')
const dragId = ref<number | null>(null)
const COLS = [
  { key: 'todo', label: 'Треба зробити' },
  { key: 'doing', label: 'В роботі' },
  { key: 'done', label: 'Готово' },
] as const

const load = async () => {
  const { data, error: e } = await sb.from('team_tasks').select('*').eq('team_id', props.teamId).order('position')
  if (e) error.value = humanError(e); else tasks.value = data as Task[]
}
onMounted(load)
props.onChange('team_tasks', load)

const col = (k: Task['status']) => tasks.value.filter(t => t.status === k)
const progress = computed(() => tasks.value.length ? Math.round(col('done').length / tasks.value.length * 100) : 0)

const act = async (p: PromiseLike<{ error: unknown }>) => {
  const { error: e } = await p
  if (e) error.value = humanError(e); else { error.value = ''; await load() }
}
const add = async () => {
  const t = newTitle.value.trim()
  if (!t) return
  newTitle.value = ''
  await act(sb.from('team_tasks').insert({ team_id: props.teamId, title: t, created_by: auth.value.me?.id }))
}
const move = (t: Task, status: Task['status']) => act(sb.from('team_tasks').update({ status, position: Date.now() / 1000 }).eq('id', t.id))
const assign = (t: Task, id: string) => act(sb.from('team_tasks').update({ assignee_id: id || null }).eq('id', t.id))
const remove = (t: Task) => act(sb.from('team_tasks').delete().eq('id', t.id))
const drop = (status: Task['status']) => {
  const t = tasks.value.find(x => x.id === dragId.value)
  dragId.value = null
  if (t && t.status !== status) move(t, status)
}
const order = ['todo', 'doing', 'done'] as const
const step = (t: Task, d: number) => move(t, order[order.indexOf(t.status) + d] ?? t.status)
</script>

<template>
  <div class="card">
    <div class="head">
      <h2>Задачі команди</h2>
      <div class="prog" :aria-label="`Виконано ${progress}%`"><div class="bar"><span :style="{ width: progress + '%' }" /></div><span class="muted small">{{ progress }}%</span></div>
    </div>
    <form class="add" @submit.prevent="add">
      <input v-model="newTitle" maxlength="200" placeholder="Нова задача, напр. «Схема БД»" aria-label="Нова задача">
      <button class="btn btn-primary">Додати</button>
    </form>
    <p v-if="error" class="err" role="alert">{{ error }}</p>
    <div class="board">
      <section v-for="c in COLS" :key="c.key" class="col" @dragover.prevent @drop="drop(c.key)">
        <h3>{{ c.label }} <span class="muted">{{ col(c.key).length }}</span></h3>
        <article v-for="t in col(c.key)" :key="t.id" class="task" draggable="true" @dragstart="dragId = t.id">
          <div class="t-title" :class="{ done: t.status === 'done' }"><span translate="no">{{ t.title }}</span></div>
          <select :value="t.assignee_id ?? ''" class="assignee" aria-label="Виконавець" @change="assign(t, ($event.target as HTMLSelectElement).value)">
            <option value="">— без виконавця —</option>
            <option v-for="m in members" :key="m.profile_id" :value="m.profile_id">{{ profileOf(m.profile_id)?.name }}</option>
          </select>
          <div class="t-acts">
            <button v-if="t.status !== 'todo'" class="mini" aria-label="Назад" @click="step(t, -1)">←</button>
            <button v-if="t.status !== 'done'" class="mini" aria-label="Далі" @click="step(t, 1)">→</button>
            <button class="mini del" aria-label="Видалити задачу" @click="remove(t)">✕</button>
          </div>
        </article>
        <p v-if="!col(c.key).length" class="muted small empty">Порожньо</p>
      </section>
    </div>
  </div>
</template>

<style scoped>
.head { display: flex; justify-content: space-between; align-items: center; gap: 12px; flex-wrap: wrap; }
.prog { display: flex; align-items: center; gap: 8px; }
.bar { width: 140px; height: 8px; background: #f3f4f6; border-radius: 999px; overflow: hidden; }
.bar span { display: block; height: 100%; background: var(--ok); }
.add { display: flex; gap: 8px; margin: 12px 0; }
.board { display: grid; grid-template-columns: repeat(3, 1fr); gap: 12px; }
@media (max-width: 760px) { .board { grid-template-columns: 1fr; } }
.col { background: #f8f8f7; border-radius: 10px; padding: 10px; min-height: 140px; }
.col h3 { font-size: 14px; margin-bottom: 8px; }
.task { background: #fff; border: 1px solid var(--line); border-radius: 8px; padding: 10px; margin-bottom: 8px; cursor: grab; display: flex; flex-direction: column; gap: 6px; }
.t-title { font-weight: 600; font-size: 14px; }
.t-title.done { text-decoration: line-through; color: var(--muted); }
.assignee { font-size: 13px; padding: 4px 6px; }
.t-acts { display: flex; gap: 4px; justify-content: flex-end; }
.mini { border: 1px solid var(--line); background: #fff; border-radius: 6px; padding: 2px 8px; cursor: pointer; font: inherit; font-size: 13px; }
.del { color: var(--muted); }
.small { font-size: 13px; }
.empty { text-align: center; padding: 12px 0; }
.err { color: var(--red); font-weight: 600; }
</style>
