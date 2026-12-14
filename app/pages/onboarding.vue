<script setup lang="ts">
const { state } = useAuth()
const route = useRoute()
const done = () => navigateTo((route.query.next as string) || '/teams')
</script>

<template>
  <div class="container page">
    <div v-if="state.me" class="card box">
      <h1>Привіт, {{ state.me.name.split(' ')[0] }}!</h1>
      <p class="muted">Розкажи коротко про себе — так команди зрозуміють, кого вони отримують. Це можна змінити пізніше.</p>
      <ProfileForm :profile="state.me" submit-label="Почати" @saved="done" />
    </div>
  </div>
</template>

<style scoped>
.page { padding-top: 40px; }
.box { max-width: 640px; margin: 0 auto; }
</style>
