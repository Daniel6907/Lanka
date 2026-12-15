// https://nuxt.com/docs/api/configuration/nuxt-config
const base = process.env.NUXT_APP_BASE_URL || '/'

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
    baseURL: base,
    head: {
      title: 'Lanka — знайди команду для проєкту',
      htmlAttrs: { lang: 'uk' },
      meta: [
        { name: 'viewport', content: 'width=device-width, initial-scale=1' },
        { name: 'theme-color', content: '#b3262e' },
        { name: 'apple-mobile-web-app-capable', content: 'yes' },
        { name: 'apple-mobile-web-app-title', content: 'Lanka' },
        { name: 'description', content: 'Lanka — платформа пошуку команд для університетських проєктів' },
      ],
      link: [
        { rel: 'manifest', href: `${base}manifest.webmanifest` },
        { rel: 'icon', type: 'image/png', href: `${base}favicon.png` },
        { rel: 'apple-touch-icon', href: `${base}icons/apple-touch-icon.png` },
      ],
    },
  },
})
