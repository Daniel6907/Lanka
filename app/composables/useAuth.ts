import type { Session } from '@supabase/supabase-js'
import type { Profile } from '~/utils/types'

interface AuthState {
  ready: boolean
  session: Session | null
  me: Profile | null
  error: string
}

let started = false

export function useAuth() {
  const state = useState<AuthState>('auth', () => ({ ready: false, session: null, me: null, error: '' }))
  const sb = useSupabase()

  const loadMe = async () => {
    const uid = state.value.session?.user.id
    if (!uid) { state.value.me = null; return }
    const { data, error } = await sb.from('profiles').select('*').eq('id', uid).single()
    if (error) state.value.error = humanError(error)
    state.value.me = (data as Profile) ?? null
  }

  const init = async () => {
    if (started) return
    started = true
    // OAuth errors come back in the URL (e.g. a non-UKD account rejected by the DB trigger)
    const params = new URLSearchParams(location.search + '&' + location.hash.replace(/^#/, ''))
    const oauthErr = params.get('error_description')
    if (oauthErr) state.value.error = humanError(decodeURIComponent(oauthErr.replace(/\+/g, ' ')))

    const { data } = await sb.auth.getSession()
    state.value.session = data.session
    await loadMe()
    state.value.ready = true
    sb.auth.onAuthStateChange(async (_e, session) => {
      const changed = session?.user.id !== state.value.session?.user.id
      state.value.session = session
      if (changed) await loadMe()
    })
  }

  const signInWithGoogle = async () => {
    const base = useRuntimeConfig().app.baseURL
    const { error } = await sb.auth.signInWithOAuth({
      provider: 'google',
      options: {
        redirectTo: location.origin + base,
        queryParams: { hd: 'ukd.edu.ua', prompt: 'select_account' },
      },
    })
    if (error) state.value.error = humanError(error)
  }

  const signOut = async () => {
    await sb.auth.signOut()
    state.value.me = null
    state.value.session = null
    await navigateTo('/')
  }

  const updateMe = async (patch: Partial<Profile>) => {
    if (!state.value.me) return
    const { data, error } = await sb.from('profiles').update(patch).eq('id', state.value.me.id).select().single()
    if (error) throw new Error(humanError(error))
    state.value.me = data as Profile
  }

  const deleteAccount = async () => {
    const { error } = await sb.rpc('delete_my_account')
    if (error) throw new Error(humanError(error))
    await sb.auth.signOut()
    state.value.me = null
    state.value.session = null
  }

  const isTeacher = computed(() => ['teacher', 'admin'].includes(state.value.me?.app_role ?? ''))
  const isAdmin = computed(() => state.value.me?.app_role === 'admin')

  return { state, init, loadMe, signInWithGoogle, signOut, updateMe, deleteAccount, isTeacher, isAdmin }
}
