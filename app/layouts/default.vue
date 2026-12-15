<script setup lang="ts">
const { state: auth, signOut, isTeacher, isAdmin } = useAuth()
const { state } = useLanka()
const me = computed(() => auth.value.me)
const menu = ref(false)
const route = useRoute()
watch(() => route.fullPath, () => { menu.value = false })

const incoming = computed(() => {
  const id = me.value?.id
  if (!id) return 0
  const mine = new Set(state.value.teams.filter(t => t.owner_id === id).map(t => t.id))
  return state.value.applications.filter(a => mine.has(a.team_id) && a.status === 'pending').length
})
import { getLang, setLang } from '~/utils/i18n'
const lang = ref<'uk' | 'en'>('uk')
onMounted(() => { lang.value = getLang() })
function switchLang() { setLang(lang.value === 'en' ? 'uk' : 'en'); location.reload() }
</script>

<template>
  <div class="shell">
    <header class="top">
      <div class="container bar">
        <NuxtLink to="/" class="logo"><span class="mark">L</span> Lanka</NuxtLink>
        <nav v-if="me && me.onboarded" class="nav" :class="{ open: menu }">
          <NuxtLink to="/teams">Команди</NuxtLink>
          <NuxtLink to="/people">Люди</NuxtLink>
          <NuxtLink to="/assignments">Завдання</NuxtLink>
          <NuxtLink to="/archive">Архів</NuxtLink>
          <NuxtLink v-if="isTeacher" to="/teacher">Викладачу</NuxtLink>
          <NuxtLink v-if="isAdmin" to="/admin">Адмін</NuxtLink>
          <NuxtLink to="/profile" class="me">
            <img v-if="me.avatar_url" :src="me.avatar_url" alt="" class="ava" referrerpolicy="no-referrer">
            <span translate="no">{{ me.name }}</span>
            <span v-if="incoming" class="badge" title="Нові заявки до твоїх команд">{{ incoming }}</span>
          </NuxtLink>
          <button class="linkish" @click="signOut">Вийти</button>
        </nav>
        <NuxtLink v-else-if="!me" to="/login" class="btn btn-primary sm">Увійти</NuxtLink>
        <NuxtLink v-else to="/onboarding" class="btn btn-primary sm">Завершити профіль</NuxtLink>
        <div class="right">
          <button class="lang" :title="lang === 'en' ? 'Українська' : 'English'" translate="no" @click="switchLang">{{ lang === 'en' ? 'UA' : 'EN' }}</button>
          <NotificationBell v-if="me && me.onboarded" />
          <button v-if="me && me.onboarded" class="burger" aria-label="Меню" @click="menu = !menu">☰</button>
        </div>
      </div>
    </header>

    <main>
      <div v-if="auth.error" class="container"><div class="card err" role="alert">{{ auth.error }}</div></div>
      <div v-if="!auth.ready" class="container loading">Завантаження…</div>
      <slot v-else />
    </main>

    <footer class="foot">
      <div class="container row">
        <span>Lanka · пошук команд для проєктів · Університет Короля Данила</span>
        <NuxtLink to="/privacy">Конфіденційність</NuxtLink>
      </div>
    </footer>
  </div>
</template>

<style scoped>
.shell { min-height: 100vh; display: flex; flex-direction: column; }
main { flex: 1; }
.top { background: #fff; border-bottom: 1px solid var(--line); position: sticky; top: 0; z-index: 20; }
.bar { display: flex; align-items: center; justify-content: space-between; height: 60px; gap: 12px; }
.logo { display: flex; align-items: center; gap: 8px; font-weight: 800; font-size: 20px; text-decoration: none; }
.mark { width: 30px; height: 30px; border-radius: 8px; background: var(--red); color: #fff; display: grid; place-items: center; font-size: 16px; }
.lang { border: 1px solid var(--line); background: #fff; border-radius: 8px; padding: 4px 8px; font-weight: 700; font-size: 12px; cursor: pointer; color: var(--muted); }
.nav { display: flex; gap: 18px; align-items: center; }
.nav a { text-decoration: none; color: var(--muted); font-weight: 600; }
.nav a.router-link-active { color: var(--red); }
.me { display: flex; align-items: center; gap: 6px; }
.ava { width: 24px; height: 24px; border-radius: 50%; }
.sm { padding: 6px 14px; font-size: 14px; }
.linkish { background: none; border: none; color: var(--muted); font: inherit; cursor: pointer; padding: 0; }
.badge { background: var(--red); color: #fff; font-size: 11px; border-radius: 999px; padding: 1px 6px; }
.right { display: flex; align-items: center; gap: 8px; order: 3; }
.burger { display: none; background: none; border: 1px solid var(--line); border-radius: 8px; font-size: 18px; padding: 4px 10px; cursor: pointer; }
.loading { padding: 60px 20px; color: var(--muted); }
.err { margin-top: 16px; color: var(--red); }
.foot { border-top: 1px solid var(--line); padding: 24px 0; color: var(--muted); font-size: 14px; margin-top: 48px; }
.row { display: flex; justify-content: space-between; gap: 12px; flex-wrap: wrap; }
@media (max-width: 860px) {
  .burger { display: block; }
  .nav { display: none; position: absolute; top: 60px; left: 0; right: 0; background: #fff; border-bottom: 1px solid var(--line); flex-direction: column; align-items: flex-start; padding: 12px 20px; gap: 12px; }
  .nav.open { display: flex; }
}
</style>
