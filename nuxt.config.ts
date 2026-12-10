// https://nuxt.com/docs/api/configuration/nuxt-config
export default defineNuxtConfig({
  compatibilityDate: '2024-04-03',
  devtools: { enabled: false },
  ssr: false,
  css: ['~/assets/css/main.css'],
  runtimeConfig: {
    public: {
      // Public anon key — safe to ship to the browser (demo RLS policies apply)
      supabaseUrl: process.env.NUXT_PUBLIC_SUPABASE_URL || 'https://miivpixefhpxxrnyyfff.supabase.co',
      supabaseKey: process.env.NUXT_PUBLIC_SUPABASE_KEY || 'sb_publishable_Tcv2mys86UkPqjwsqUonoA_nuM_1qly',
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
