<script setup lang="ts">
const { state, me, logout } = useLanka()
const route = useRoute()

const incoming = computed(() => {
  const id = state.value.meId
  if (!id) return 0
  const mine = new Set(state.value.teams.filter(t => t.ownerId === id).map(t => t.id))
  return state.value.applications.filter(a => mine.has(a.teamId) && a.status === 'pending').length
})
</script>

<template>
  <div class="shell">
    <header class="top">
      <div class="container bar">
        <NuxtLink to="/" class="logo">
          <span class="mark">L</span> Lanka <span class="live">● live</span>
        </NuxtLink>
        <nav class="nav">
          <NuxtLink to="/teams">Команди</NuxtLink>
          <NuxtLink to="/teams/new" class="hide-sm">Створити</NuxtLink>
          <template v-if="me">
            <NuxtLink to="/profile" class="profile-link">
              {{ me.name }}
              <span v-if="incoming" class="badge" title="Нові заявки до твоїх команд">{{ incoming }}</span>
            </NuxtLink>
            <button class="linkish hide-sm" @click="logout">Вийти</button>
          </template>
          <NuxtLink v-else to="/join" class="btn btn-primary sm">Увійти</NuxtLink>
        </nav>
      </div>
    </header>

    <div v-if="state.ready && !me && route.path !== '/join'" class="hint">
      <div class="container">
        Щоб подавати заявки і створювати команди, <NuxtLink to="/join">увійди або створи профіль</NuxtLink> — це 10 секунд.
      </div>
    </div>

    <main>
      <div v-if="state.error" class="container"><div class="card err">Не вдалося підключитися до бази: {{ state.error }}</div></div>
      <div v-else-if="!state.ready" class="container loading">Завантаження…</div>
      <slot v-else />
    </main>

    <footer class="foot">
      <div class="container">
        Lanka · live-демо (Nuxt + Supabase/PostgreSQL, realtime) · Університет Короля Данила, ІПЗ
      </div>
    </footer>
  </div>
</template>

<style scoped>
.shell { min-height: 100vh; display: flex; flex-direction: column; }
main { flex: 1; }
.top { background: #fff; border-bottom: 1px solid var(--line); position: sticky; top: 0; z-index: 10; }
.bar { display: flex; align-items: center; justify-content: space-between; height: 60px; }
.logo { display: flex; align-items: center; gap: 8px; font-weight: 800; font-size: 20px; text-decoration: none; }
.mark { width: 30px; height: 30px; border-radius: 8px; background: var(--red); color: #fff; display: grid; place-items: center; font-size: 16px; }
.live { font-size: 12px; color: var(--ok); font-weight: 600; }
.nav { display: flex; gap: 18px; align-items: center; }
.nav a { text-decoration: none; color: var(--muted); font-weight: 600; }
.nav a.router-link-active { color: var(--red); }
.nav a.btn { color: #fff; }
.sm { padding: 6px 14px; font-size: 14px; }
.linkish { background: none; border: none; color: var(--muted); font: inherit; cursor: pointer; padding: 0; }
.badge { background: var(--red); color: #fff; font-size: 11px; border-radius: 999px; padding: 1px 6px; margin-left: 4px; }
.hint { background: #fff7ed; border-bottom: 1px solid #fed7aa; padding: 10px 0; font-size: 14px; }
.loading { padding: 60px 20px; color: var(--muted); }
.err { margin-top: 24px; color: var(--red); }
.foot { border-top: 1px solid var(--line); padding: 24px 0; color: var(--muted); font-size: 14px; margin-top: 48px; }
</style>
