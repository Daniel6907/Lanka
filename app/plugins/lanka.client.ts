export default defineNuxtPlugin(async () => {
  const router = useRouter()
  // GitHub Pages deep links: 404.html sends /Lanka/dev/teams/5 here as ?r=teams/5
  const r = new URLSearchParams(location.search).get('r')
  if (r) await router.replace('/' + r.replace(/^\/+/, ''))

  const auth = useAuth()
  await auth.init()
  // Drop the one-time OAuth code from the address bar after sign-in
  const u = new URL(location.href)
  if (u.searchParams.has('code')) { u.searchParams.delete('code'); history.replaceState(history.state, '', u.pathname + u.search + u.hash) }
  const lanka = useLanka()
  watch(() => auth.state.value.me?.id, (id) => { if (id) lanka.start() }, { immediate: true })
})
