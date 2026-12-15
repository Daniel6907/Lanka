import { EN, EN_PATTERNS, EN_GROUPS } from './i18n-en'

export type Lang = 'uk' | 'en'
const KEY = 'lanka.lang'

export function getLang(): Lang {
  try { return localStorage.getItem(KEY) === 'en' ? 'en' : 'uk' } catch { return 'uk' }
}
export function setLang(l: Lang) {
  try { localStorage.setItem(KEY, l) } catch {}
}
export const locale = () => (getLang() === 'en' ? 'en-GB' : 'uk-UA')

/** Translate one Ukrainian UI string to English. Returns null when there is nothing to translate. */
export function translate(raw: string): string | null {
  const s = raw.trim()
  if (!s || !/[А-Яа-яІіЇїЄєҐґ]/.test(s)) return null
  const hit = EN[s] ?? EN_GROUPS[s]
  if (hit) return raw.replace(s, hit)
  for (const [re, out] of EN_PATTERNS) {
    const m = s.match(re)
    if (!m) continue
    const res = out.replace(/\$(\d)/g, (_, i) => {
      const g = m[+i] ?? ''
      return EN[g] ?? EN_GROUPS[g] ?? translate(g)?.trim() ?? g
    })
    return raw.replace(s, res)
  }
  return null
}
