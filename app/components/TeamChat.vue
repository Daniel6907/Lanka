<script setup lang="ts">
import type { Message } from '~/utils/types'

const props = defineProps<{ teamId: number, teamTitle: string, onChange: (t: string, fn: () => void) => void }>()
const sb = useSupabase()
const { profileOf } = useLanka()
const { state: auth } = useAuth()
const meId = computed(() => auth.value.me?.id)

const msgs = ref<Message[]>([])
const urls = ref<Record<string, string>>({})
const text = ref('')
const error = ref('')
const sending = ref(false)
const list = ref<HTMLElement | null>(null)
const fileInput = ref<HTMLInputElement | null>(null)
const MAX = 50 * 1024 * 1024

const scrollDown = () => nextTick(() => { if (list.value) list.value.scrollTop = list.value.scrollHeight })

const load = async () => {
  const { data, error: e } = await sb.from('messages').select('*').eq('team_id', props.teamId)
    .order('created_at', { ascending: false }).limit(200)
  if (e) { error.value = humanError(e); return }
  msgs.value = (data as Message[]).reverse()
  const need = msgs.value.map(m => m.file_path).filter((p): p is string => !!p && !urls.value[p])
  if (need.length) {
    const { data: signed } = await sb.storage.from('team-files').createSignedUrls(need, 60 * 60)
    signed?.forEach(s => { if (s.signedUrl && s.path) urls.value[s.path] = s.signedUrl })
  }
  scrollDown()
}
onMounted(load)
props.onChange('messages', load)

const post = async (row: Partial<Message>) => {
  const { error: e } = await sb.from('messages').insert({ team_id: props.teamId, author_id: meId.value, ...row })
  if (e) throw new Error(humanError(e))
}

const sendText = async () => {
  const body = text.value.trim()
  if (!body || sending.value) return
  sending.value = true; error.value = ''
  try { await post({ kind: 'text', body }); text.value = ''; await load() }
  catch (e) { error.value = (e as Error).message } finally { sending.value = false }
}

const upload = async (file: Blob, name: string, kind: Message['kind']) => {
  if (file.size > MAX) { error.value = 'Файл більший за 50 МБ.'; return }
  sending.value = true; error.value = ''
  try {
    const safe = name.replace(/[^\w.\-]+/g, '_').slice(-80)
    const path = `${props.teamId}/${crypto.randomUUID()}-${safe}`
    const { error: e } = await sb.storage.from('team-files').upload(path, file, { contentType: file.type || undefined })
    if (e) throw new Error(humanError(e))
    await post({ kind, file_path: path, file_name: name, file_size: file.size })
    await load()
  } catch (e) { error.value = (e as Error).message } finally { sending.value = false }
}

const pick = async (ev: Event) => {
  const f = (ev.target as HTMLInputElement).files?.[0]
  ;(ev.target as HTMLInputElement).value = ''
  if (!f) return
  const kind = f.type.startsWith('image/') ? 'image' : f.type.startsWith('video/') ? 'video' : 'file'
  await upload(f, f.name, kind)
}

// Voice messages
const recording = ref(false)
const recSeconds = ref(0)
let rec: MediaRecorder | null = null
let chunks: Blob[] = []
let tick: ReturnType<typeof setInterval> | null = null
const startRec = async () => {
  error.value = ''
  try {
    const stream = await navigator.mediaDevices.getUserMedia({ audio: true })
    const mime = MediaRecorder.isTypeSupported('audio/webm') ? 'audio/webm' : 'audio/mp4'
    rec = new MediaRecorder(stream, { mimeType: mime })
    chunks = []
    rec.ondataavailable = e => chunks.push(e.data)
    rec.onstop = async () => {
      stream.getTracks().forEach(t => t.stop())
      if (recSeconds.value < 1) return
      const blob = new Blob(chunks, { type: mime })
      await upload(blob, `voice-${Date.now()}.${mime.includes('webm') ? 'webm' : 'm4a'}`, 'voice')
    }
    rec.start()
    recording.value = true; recSeconds.value = 0
    tick = setInterval(() => { recSeconds.value++; if (recSeconds.value >= 300) stopRec() }, 1000)
  } catch { error.value = 'Немає доступу до мікрофона. Дозволь його в браузері.' }
}
const stopRec = () => { if (tick) clearInterval(tick); recording.value = false; rec?.state === 'recording' && rec.stop() }

// Video calls (Jitsi)
const callRoom = ref<string | null>(null)
const inCall = ref(false)
const startCall = async (announce: boolean) => {
  if (!callRoom.value) {
    const { data, error: e } = await sb.from('team_secrets').select('call_room').eq('team_id', props.teamId).single()
    if (e) { error.value = humanError(e); return }
    callRoom.value = data.call_room
  }
  if (announce) { try { await post({ kind: 'call', body: 'розпочав відеодзвінок' }) } catch { /* the call still opens */ } }
  inCall.value = true
}
const jitsiUrl = computed(() => {
  const me = auth.value.me
  const cfg = '#config.prejoinPageEnabled=false&config.disableDeepLinking=true'
    + `&userInfo.displayName=${encodeURIComponent(JSON.stringify(me?.name ?? ''))}`
  return `https://meet.jit.si/lanka-${callRoom.value}${cfg}`
})

const remove = async (m: Message) => {
  const { error: e } = await sb.from('messages').delete().eq('id', m.id)
  if (e) error.value = humanError(e); else await load()
}
const onKey = (e: KeyboardEvent) => { if (e.key === 'Enter' && !e.shiftKey) { e.preventDefault(); sendText() } }
</script>

<template>
  <div class="card chat">
    <div class="head">
      <h2>Чат команди</h2>
      <button class="btn btn-primary sm" @click="startCall(true)">📹 Відеодзвінок</button>
    </div>

    <div ref="list" class="list" aria-live="polite">
      <p v-if="!msgs.length" class="muted empty">Повідомлень ще немає. Напиши першим!</p>
      <div v-for="m in msgs" :key="m.id" class="msg" :class="{ mine: m.author_id === meId }">
        <Avatar :name="profileOf(m.author_id)?.name" :src="profileOf(m.author_id)?.avatar_url" :size="30" />
        <div class="bubble">
          <div class="meta"><b>{{ profileOf(m.author_id)?.name ?? 'Видалений користувач' }}</b> <span class="muted">{{ fmtTime(m.created_at) }}</span>
            <button v-if="m.author_id === meId" class="x" aria-label="Видалити повідомлення" @click="remove(m)">✕</button>
            <span v-else class="x"><ReportButton target-type="message" :target-id="m.id" compact label="Поскаржитись на повідомлення" /></span>
          </div>
          <p v-if="m.kind === 'text'" class="body"><span translate="no">{{ m.body }}</span></p>
          <div v-else-if="m.kind === 'call'" class="call">📹 <span translate="no">{{ m.body }}</span> <button class="linkish" @click="startCall(false)">Приєднатися</button></div>
          <template v-else-if="m.file_path && urls[m.file_path]">
            <a v-if="m.kind === 'image'" :href="urls[m.file_path]" target="_blank" rel="noopener"><img :src="urls[m.file_path]" :alt="m.file_name ?? 'фото'" class="media"></a>
            <video v-else-if="m.kind === 'video'" :src="urls[m.file_path]" controls preload="metadata" class="media" />
            <audio v-else-if="m.kind === 'voice'" :src="urls[m.file_path]" controls preload="metadata" />
            <a v-else :href="urls[m.file_path]" target="_blank" rel="noopener" class="file">📎 <span translate="no">{{ m.file_name }}</span> <span class="muted">{{ fmtSize(m.file_size) }}</span></a>
          </template>
          <p v-else class="muted small">Завантаження файлу…</p>
        </div>
      </div>
    </div>

    <p v-if="error" class="err" role="alert">{{ error }}</p>
    <div class="composer">
      <input ref="fileInput" type="file" hidden accept="image/*,video/*,.pdf,.doc,.docx,.ppt,.pptx,.xls,.xlsx,.zip,.txt" @change="pick">
      <button class="icon" :disabled="sending || recording" aria-label="Додати фото, відео або файл" title="Фото, відео, файл" @click="fileInput?.click()">📎</button>
      <textarea v-model="text" rows="1" maxlength="4000" placeholder="Повідомлення…" aria-label="Повідомлення" :disabled="recording" @keydown="onKey" />
      <button v-if="!recording" class="icon" :disabled="sending" aria-label="Записати голосове" title="Голосове" @click="startRec">🎤</button>
      <button v-else class="icon rec" aria-label="Зупинити і надіслати голосове" @click="stopRec">⏹ {{ recSeconds }}с</button>
      <button class="btn btn-primary" :disabled="sending || !text.trim()" @click="sendText">Надіслати</button>
    </div>

    <div v-if="inCall && callRoom" class="overlay">
      <div class="callbox">
        <div class="callhead"><b>Дзвінок: {{ teamTitle }}</b><button class="btn btn-ghost sm" @click="inCall = false">Завершити</button></div>
        <iframe :src="jitsiUrl" allow="camera; microphone; display-capture; fullscreen; autoplay" title="Відеодзвінок команди" />
      </div>
    </div>
  </div>
</template>

<style scoped>
.chat { display: flex; flex-direction: column; }
.head { display: flex; justify-content: space-between; align-items: center; margin-bottom: 8px; }
.list { height: 460px; overflow-y: auto; display: flex; flex-direction: column; gap: 12px; padding: 8px 4px; border-top: 1px solid var(--line); border-bottom: 1px solid var(--line); }
.empty { text-align: center; margin: auto; }
.msg { display: flex; gap: 8px; align-items: flex-start; max-width: 85%; }
.msg.mine { align-self: flex-end; flex-direction: row-reverse; }
.bubble { background: #f3f4f6; border-radius: 12px; padding: 8px 12px; min-width: 120px; }
.mine .bubble { background: #fde8e9; }
.meta { font-size: 12px; display: flex; gap: 6px; align-items: center; }
.x { background: none; border: none; color: var(--muted); cursor: pointer; font-size: 11px; margin-left: auto; }
.body { margin: 4px 0 0; white-space: pre-wrap; word-break: break-word; }
.media { max-width: 320px; max-height: 260px; border-radius: 8px; margin-top: 6px; display: block; }
audio { margin-top: 6px; max-width: 260px; }
.file { display: inline-block; margin-top: 6px; }
.call { margin-top: 4px; }
.composer { display: flex; gap: 8px; align-items: flex-end; margin-top: 10px; }
.composer textarea { resize: none; min-height: 42px; }
.icon { border: 1px solid var(--line); background: #fff; border-radius: 8px; padding: 9px 11px; cursor: pointer; font-size: 16px; }
.rec { color: var(--red); font-weight: 700; font-size: 14px; white-space: nowrap; }
.sm { padding: 6px 12px; font-size: 14px; }
.small { font-size: 13px; }
.linkish { background: none; border: none; color: var(--red); font: inherit; cursor: pointer; text-decoration: underline; }
.err { color: var(--red); font-weight: 600; }
.overlay { position: fixed; inset: 0; background: rgba(0, 0, 0, .6); display: grid; place-items: center; z-index: 60; padding: 16px; }
.callbox { background: #111; border-radius: 12px; width: min(1100px, 100%); height: min(720px, 92vh); display: flex; flex-direction: column; overflow: hidden; }
.callhead { display: flex; justify-content: space-between; align-items: center; padding: 10px 14px; color: #fff; }
.callbox iframe { flex: 1; border: 0; width: 100%; }
@media (max-width: 560px) { .list { height: 60vh; } .media { max-width: 220px; } }
</style>
