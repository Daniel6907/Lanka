<script setup lang="ts">
const { state } = useLanka()
const pending = computed(() => state.value.applications.filter(a => a.status === 'pending').length)
</script>

<template>
  <div class="shell">
    <header class="top">
      <div class="container bar">
        <NuxtLink to="/" class="logo">
          <span class="mark">L</span> Lanka
        </NuxtLink>
        <nav class="nav">
          <NuxtLink to="/teams">Команди</NuxtLink>
          <NuxtLink to="/teams/new" class="hide-sm">Створити</NuxtLink>
          <NuxtLink to="/profile" class="profile-link">
            Профіль
            <span v-if="pending" class="badge">{{ pending }}</span>
          </NuxtLink>
        </nav>
      </div>
    </header>
    <main>
      <slot />
    </main>
    <footer class="foot">
      <div class="container">
        Lanka · демо-версія · Університет Короля Данила, ІПЗ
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
.nav { display: flex; gap: 20px; align-items: center; }
.nav a { text-decoration: none; color: var(--muted); font-weight: 600; }
.nav a.router-link-active { color: var(--red); }
.profile-link { position: relative; }
.badge { background: var(--red); color: #fff; font-size: 11px; border-radius: 999px; padding: 1px 6px; margin-left: 4px; }
.foot { border-top: 1px solid var(--line); padding: 24px 0; color: var(--muted); font-size: 14px; margin-top: 48px; }
</style>
