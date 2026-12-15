export default defineNuxtPlugin(() => {
  if (!('serviceWorker' in navigator) || import.meta.dev) return
  const base = useRuntimeConfig().app.baseURL
  const register = () => navigator.serviceWorker.register(`${base}sw.js`, { scope: base }).catch(() => { /* app still works without it */ })
  // the SPA can boot after the load event has already fired
  document.readyState === 'complete' ? register() : window.addEventListener('load', register)
})
