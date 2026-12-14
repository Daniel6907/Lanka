<script setup lang="ts">
import type { Profile, Role } from '~/utils/types'

const props = defineProps<{ profile: Profile, submitLabel: string }>()
const emit = defineEmits<{ saved: [] }>()
const { updateMe } = useAuth()

const name = ref(props.profile.name)
const teamRole = ref<Role>(props.profile.team_role)
const course = ref<number | null>(props.profile.course)
const skills = ref(props.profile.skills.join(', '))
const bio = ref(props.profile.bio)
const telegram = ref(props.profile.telegram ?? '')
const busy = ref(false)
const error = ref('')
const ok = ref(false)

const save = async () => {
  error.value = ''; ok.value = false
  if (name.value.trim().length < 2) { error.value = 'Вкажи ім’я — хоча б 2 символи.'; return }
  busy.value = true
  try {
    await updateMe({
      name: name.value.trim(), team_role: teamRole.value, course: course.value ? Number(course.value) : null,
      skills: skills.value.split(',').map(s => s.trim()).filter(Boolean).slice(0, 20),
      bio: bio.value.trim(), telegram: telegram.value.trim().replace(/^@/, '') || null, onboarded: true,
    })
    ok.value = true
    emit('saved')
  } catch (e) { error.value = (e as Error).message } finally { busy.value = false }
}
</script>

<template>
  <form class="form" @submit.prevent="save">
    <div class="field"><label for="pf-name">Ім’я та прізвище</label><input id="pf-name" v-model="name" maxlength="60" autocomplete="name"></div>
    <div class="two">
      <div class="field">
        <label for="pf-role">Твоя роль у команді</label>
        <select id="pf-role" v-model="teamRole"><option v-for="r in ROLES" :key="r" :value="r">{{ ROLE_LABELS[r] }}</option></select>
      </div>
      <div class="field">
        <label for="pf-course">Курс</label>
        <select id="pf-course" v-model="course"><option :value="null">—</option><option v-for="c in [1, 2, 3, 4, 5, 6]" :key="c" :value="c">{{ c }}</option></select>
      </div>
    </div>
    <div class="field"><label for="pf-skills">Навички (через кому)</label><input id="pf-skills" v-model="skills" placeholder="React, Figma, SQL"></div>
    <div class="field"><label for="pf-bio">Про себе</label><textarea id="pf-bio" v-model="bio" rows="3" maxlength="500" placeholder="Чим можеш бути корисний команді" /></div>
    <div class="field"><label for="pf-tg">Telegram (необов’язково)</label><input id="pf-tg" v-model="telegram" maxlength="40" placeholder="@username"></div>
    <p v-if="error" class="err" role="alert">{{ error }}</p>
    <p v-if="ok" class="ok" role="status">Збережено.</p>
    <button class="btn btn-primary" :disabled="busy">{{ busy ? 'Зберігаю…' : submitLabel }}</button>
  </form>
</template>

<style scoped>
.two { display: grid; grid-template-columns: 1fr 1fr; gap: 12px; }
@media (max-width: 560px) { .two { grid-template-columns: 1fr; } }
.err { color: var(--red); font-weight: 600; }
.ok { color: var(--ok); font-weight: 600; }
</style>
