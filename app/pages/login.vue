<script setup lang="ts">
const { signInWithGoogle, state } = useAuth()
const busy = ref(false)
const go = async () => { busy.value = true; await signInWithGoogle(); busy.value = false }
</script>

<template>
  <div class="container page">
    <div class="card box">
      <span class="mark">L</span>
      <h1>Вхід у Lanka</h1>
      <p class="muted">Увійди через корпоративну пошту УКД. Інші акаунти не пропустить.</p>
      <button class="btn btn-primary big" :disabled="busy" @click="go">
        <svg width="18" height="18" viewBox="0 0 48 48" aria-hidden="true"><path fill="#fff" d="M44.5 20H24v8.5h11.8C34.7 33.9 30.1 37 24 37c-7.2 0-13-5.8-13-13s5.8-13 13-13c3.1 0 5.9 1.1 8.1 2.9l6.4-6.4C34.6 4.1 29.6 2 24 2 11.8 2 2 11.8 2 24s9.8 22 22 22c11 0 21-8 21-22 0-1.3-.2-2.7-.5-4z" /></svg>
        Увійти через Google УКД
      </button>
      <p v-if="state.error" class="err" role="alert">{{ state.error }}</p>
      <p class="muted small">Входячи, ти погоджуєшся з <NuxtLink to="/privacy">політикою конфіденційності</NuxtLink>.</p>
    </div>
  </div>
</template>

<style scoped>
.page { padding-top: 64px; }
.box { max-width: 440px; margin: 0 auto; text-align: center; padding: 36px 28px; }
.mark { width: 48px; height: 48px; border-radius: 12px; background: var(--red); color: #fff; display: inline-grid; place-items: center; font-size: 24px; font-weight: 800; margin-bottom: 12px; }
.big { width: 100%; justify-content: center; padding: 12px; margin: 16px 0 8px; }
.err { color: var(--red); font-weight: 600; }
.small { font-size: 13px; }
</style>
