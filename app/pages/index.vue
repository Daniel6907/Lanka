<script setup lang="ts">
const { state: auth } = useAuth()
const signedIn = computed(() => !!auth.value.me)
</script>

<template>
  <div>
    <section class="hero">
      <div class="container">
        <span class="chip chip-role">Для студентів і викладачів УКД</span>
        <h1>Знайди команду для проєкту<br>за 5 хвилин, а не за тиждень у чатах</h1>
        <p class="lead">Lanka збирає команди за ролями, дає їм дошку задач і чат із дзвінками, а викладачу — живу картину того, як працює кожна команда.</p>
        <div class="cta">
          <NuxtLink v-if="signedIn" to="/teams" class="btn btn-primary">До команд →</NuxtLink>
          <NuxtLink v-else to="/login" class="btn btn-primary">Увійти через пошту УКД →</NuxtLink>
        </div>
      </div>
    </section>

    <section class="container features">
      <div class="card f"><div class="n">1</div><h3>Команди за ролями</h3><p class="muted">Видно, кому бракує бекендера, QA чи PM. Подаєш заявку — капітан приймає.</p></div>
      <div class="card f"><div class="n">2</div><h3>Робота разом наживо</h3><p class="muted">Опис команди редагуєте одночасно, дошка задач оновлюється в усіх одразу.</p></div>
      <div class="card f"><div class="n">3</div><h3>Чат і дзвінки</h3><p class="muted">Повідомлення, фото, відео, голосові та відеодзвінок команди в один клік.</p></div>
      <div class="card f"><div class="n">4</div><h3>Режим викладача</h3><p class="muted">Завдання на N команд, код для групи й аналітика: хто без команди, хто відстає.</p></div>
    </section>
  </div>
</template>

<style scoped>
.hero { background: linear-gradient(160deg, #fff 0%, #fdf0f0 100%); border-bottom: 1px solid var(--line); padding: 64px 0 48px; }
.hero h1 { font-size: clamp(28px, 4.5vw, 46px); font-weight: 800; margin: 14px 0; letter-spacing: -.02em; }
.lead { font-size: 18px; color: var(--muted); max-width: 640px; }
.cta { display: flex; gap: 12px; margin-top: 24px; flex-wrap: wrap; }
.features { display: grid; grid-template-columns: repeat(auto-fit, minmax(220px, 1fr)); gap: 16px; margin-top: 40px; }
.f p { margin: 0; }
.n { width: 32px; height: 32px; border-radius: 50%; background: var(--red); color: #fff; display: grid; place-items: center; font-weight: 700; margin-bottom: 10px; }
</style>
