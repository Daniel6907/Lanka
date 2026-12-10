<script setup lang="ts">
import { ROLES, ROLE_LABELS, type Role } from '~/data/mock'

const { state, register, loginAs } = useLanka()
const router = useRouter()

const name = ref('')
const role = ref<Role>('Frontend')
const course = ref(3)
const skills = ref('')
const bio = ref('')
const busy = ref(false)
const error = ref('')
const pick = ref('')

const submit = async () => {
  if (name.value.trim().length < 2) { error.value = 'Вкажи ім’я (хоча б 2 символи).'; return }
  busy.value = true; error.value = ''
  try {
    await register({
      name: name.value.trim(), role: role.value, course: Number(course.value),
      skills: skills.value.split(',').map(s => s.trim()).filter(Boolean), bio: bio.value.trim(),
    })
    router.push('/teams')
  } catch (e) { error.value = (e as Error).message } finally { busy.value = false }
}

const enter = () => { if (pick.value) { loginAs(pick.value); router.push('/profile') } }
const sorted = computed(() => [...state.value.profiles].sort((a, b) => a.name.localeCompare(b.name, 'uk')))
</script>

<template>
  <div class="container page">
    <div class="layout">
      <div class="card">
        <h1>Створити профіль</h1>
        <p class="muted">Без пароля — для демо достатньо імені. Профіль побачать інші учасники.</p>
        <div class="field"><label for="n">Ім’я</label><input id="n" v-model="name" placeholder="Напр. Даніїл К."></div>
        <div class="two">
          <div class="field">
            <label for="r">Твоя роль</label>
            <select id="r" v-model="role"><option v-for="r in ROLES" :key="r" :value="r">{{ ROLE_LABELS[r] }}</option></select>
          </div>
          <div class="field">
            <label for="c">Курс</label>
            <select id="c" v-model="course"><option v-for="c in [1, 2, 3, 4, 5, 6]" :key="c" :value="c">{{ c }}</option></select>
          </div>
        </div>
        <div class="field"><label for="s">Навички (через кому)</label><input id="s" v-model="skills" placeholder="React, Figma, SQL"></div>
        <div class="field"><label for="b">Про себе</label><textarea id="b" v-model="bio" rows="2" placeholder="Коротко, чим можеш бути корисний команді" /></div>
        <p v-if="error" class="err">{{ error }}</p>
        <button class="btn btn-primary" :disabled="busy" @click="submit">{{ busy ? 'Створюю…' : 'Створити і увійти' }}</button>
      </div>

      <div class="card">
        <h2>Вже є профіль?</h2>
        <p class="muted">Обери себе зі списку — зручно, щоб зайти з іншого пристрою.</p>
        <div class="field">
          <select v-model="pick">
            <option value="">— обери профіль —</option>
            <option v-for="p in sorted" :key="p.id" :value="p.id">{{ p.name }} · {{ p.role }}</option>
          </select>
        </div>
        <button class="btn btn-ghost" :disabled="!pick" @click="enter">Увійти</button>
      </div>
    </div>
  </div>
</template>

<style scoped>
.page { padding-top: 32px; }
.layout { display: grid; grid-template-columns: 1.4fr 1fr; gap: 16px; align-items: start; }
@media (max-width: 820px) { .layout { grid-template-columns: 1fr; } }
.two { display: grid; grid-template-columns: 1fr 1fr; gap: 12px; }
.err { color: var(--red); font-weight: 600; }
</style>
