// https://nuxt.com/docs/api/configuration/nuxt-config
export default defineNuxtConfig({
  compatibilityDate: '2024-04-03',
  devtools: { enabled: false },
  css: ['~/assets/css/main.css'],
  nitro: {
    prerender: {
      routes: ['/', '/teams', '/teams/new', '/profile', '/teams/1', '/teams/2', '/teams/3', '/teams/4', '/teams/5', '/teams/6'],
    },
  },
  app: {
    baseURL: process.env.NUXT_APP_BASE_URL || '/',
    head: {
      title: 'Lanka — знайди команду для проєкту',
      htmlAttrs: { lang: 'uk' },
      meta: [
        { name: 'viewport', content: 'width=device-width, initial-scale=1' },
        { name: 'description', content: 'Lanka — платформа пошуку команд для університетських проєктів' },
      ],
    },
  },
})
