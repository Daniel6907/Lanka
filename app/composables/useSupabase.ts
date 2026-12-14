import { createClient, type SupabaseClient } from '@supabase/supabase-js'

let client: SupabaseClient | null = null

export function useSupabase() {
  if (!client) {
    const cfg = useRuntimeConfig().public
    client = createClient(cfg.supabaseUrl as string, cfg.supabaseKey as string, {
      auth: { persistSession: true, autoRefreshToken: true, detectSessionInUrl: true, flowType: 'pkce' },
    })
  }
  return client
}
