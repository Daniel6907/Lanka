<script setup lang="ts">
const { state } = useLanka()
const openSlots = computed(() => state.value.teams.reduce((n, t) => n + t.openRoles.length, 0))
const latest = computed(() => [...state.value.teams].sort((a, b) => b.createdAt.localeCompare(a.createdAt)).slice(0, 3))
</script>

<template>
  <div>
    <section class="hero">
      <div class="container">
        <span class="chip chip-role">Для студентів УКД</span>
        <h1>Знайди команду для проєкту<br>за 5 хвилин, а не за тиждень у чатах</h1>
        <p class="lead">
          Lanka збирає команди за ролями: видно, кого бракує — бекендера, QA чи PM,
          і хто вже готовий долучитися.
        </p>
        <div class="cta">
          <NuxtLink to="/teams" class="btn btn-primary">Знайти команду →</NuxtLink>
          <NuxtLink to="/teams/new" class="btn btn-ghost">Створити свою</NuxtLink>
        </div>
        <div class="stats">
          <div><b>{{ state.teams.length }}</b><span>активних команд</span></div>
          <div><b>{{ openSlots }}</b><span>відкритих ролей</span></div>
          <div><b>7</b><span>ролей у проєкті</span></div>
        </div>
      </div>
    </section>

    <section class="container how">
      <h2>Як це працює</h2>
      <div class="steps">
        <div class="card"><div class="n">1</div><h3>Профіль</h3><p class="muted">Вкажи свою роль, курс і стек технологій.</p></div>
        <div class="card"><div class="n">2</div><h3>Пошук</h3><p class="muted">Фільтруй команди за роллю, якої їм бракує, і за стеком.</p></div>
        <div class="card"><div class="n">3</div><h3>Заявка</h3><p class="muted">Подай заявку на конкретну роль — капітан команди її розгляне.</p></div>
      </div>
    </section>

    <section class="container">
      <div class="head">
        <h2>Нові команди</h2>
        <NuxtLink to="/teams" class="muted">Усі команди →</NuxtLink>
      </div>
      <div class="grid-3">
        <TeamCard v-for="t in latest" :key="t.id" :team="t" />
      </div>
    </section>
  </div>
</template>

<style scoped>
.hero { background: linear-gradient(160deg, #fff 0%, #fdf0f0 100%); border-bottom: 1px solid var(--line); padding: 64px 0 48px; }
.hero h1 { font-size: clamp(28px, 4.5vw, 46px); font-weight: 800; margin: 14px 0; letter-spacing: -.02em; }
.lead { font-size: 18px; color: var(--muted); max-width: 620px; }
.cta { display: flex; gap: 12px; margin: 24px 0 36px; flex-wrap: wrap; }
.stats { display: flex; gap: 40px; flex-wrap: wrap; }
.stats div { display: flex; flex-direction: column; }
.stats b { font-size: 32px; color: var(--red); }
.stats span { color: var(--muted); font-size: 14px; }
.how { margin: 48px auto; }
.steps { display: grid; grid-template-columns: repeat(auto-fit, minmax(220px, 1fr)); gap: 16px; margin-top: 16px; }
.steps p { margin: 0; }
.n { width: 32px; height: 32px; border-radius: 50%; background: var(--red); color: #fff; display: grid; place-items: center; font-weight: 700; margin-bottom: 10px; }
.head { display: flex; justify-content: space-between; align-items: baseline; margin-bottom: 16px; }
.head a { text-decoration: none; }
</style>
