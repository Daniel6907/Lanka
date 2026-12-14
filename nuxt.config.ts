// https://nuxt.com/docs/api/configuration/nuxt-config
export default defineNuxtConfig({
  compatibilityDate: '2024-04-03',
  devtools: { enabled: false },
  ssr: false,
  css: ['~/assets/css/main.css'],
  runtimeConfig: {
    public: {
      // Publishable key — safe in the browser; access is enforced by RLS. dev branch → lanka-dev project.
      supabaseUrl: process.env.NUXT_PUBLIC_SUPABASE_URL || 'https://gtpklsontczmwxedewke.supabase.co',
      supabaseKey: process.env.NUXT_PUBLIC_SUPABASE_KEY || 'sb_publishable_RbfIfrRGqdaDn5XT3lHZ0A_aQlYCMCJ',
    },
  },
  app: {
    baseURL: process.env.NUXT_APP_BASE_URL || '/',
    head: {
      title: 'Lanka — знайди команду для проєкту',
      htmlAttrs: { lang: 'uk' },
      meta: [
        { name: 'viewport', content: 'width=device-width, initial-scale=1' },
        { name: 'theme-color', content: '#b3262e' },
        { name: 'description', content: 'Lanka — платформа пошуку команд для університетських проєктів' },
      ],
    },
  },
})
