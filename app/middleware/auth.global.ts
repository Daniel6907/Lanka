const PUBLIC = new Set(['/', '/login', '/privacy'])

export default defineNuxtRouteMiddleware(async (to) => {
  if (import.meta.server) return
  const { state, init } = useAuth()
  if (!state.value.ready) await init()
  const me = state.value.me
  if (!me) {
    if (PUBLIC.has(to.path)) return
    return navigateTo({ path: '/login', query: { next: to.fullPath } })
  }
  if (!me.onboarded && to.path !== '/onboarding' && !PUBLIC.has(to.path)) {
    return navigateTo({ path: '/onboarding', query: { next: to.fullPath } })
  }
  if (to.path === '/login') return navigateTo('/teams')
  if (to.path.startsWith('/admin') && me.app_role !== 'admin') return navigateTo('/teams')
  if (to.path.startsWith('/teacher') && !['teacher', 'admin'].includes(me.app_role)) return navigateTo('/teams')
})
