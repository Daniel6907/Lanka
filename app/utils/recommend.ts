import type { Profile, Team } from './types'

export interface Recommendation { team: Team, score: number, reasons: string[] }

const norm = (s: string) => s.trim().toLowerCase().replace(/[\s.\-_]+/g, '')

/**
 * Ranks open public teams for a student: an open slot for their own role matters most,
 * then overlap between their skills and the team's stack, then an unhurried deadline.
 */
export function recommendTeams(me: Profile, teams: Team[], excludeIds: Set<number>, now = Date.now(), limit = 3): Recommendation[] {
  const skills = new Set(me.skills.map(norm))
  const out: Recommendation[] = []
  for (const t of teams) {
    if (t.assignment_id !== null || t.status !== 'recruiting' || !t.open_roles.length || excludeIds.has(t.id)) continue
    let score = 0
    const reasons: string[] = []
    if (t.open_roles.includes(me.team_role)) { score += 5; reasons.push(`шукають ${me.team_role}`) }
    const common = t.stack.filter(s => skills.has(norm(s)))
    if (common.length) { score += 2 * common.length; reasons.push(`твій стек: ${common.join(', ')}`) }
    if (t.deadline) {
      const days = (Date.parse(t.deadline) - now) / 864e5
      if (days < 0) continue
      if (days >= 14) score += 1
    }
    if (score >= 3) out.push({ team: t, score, reasons })
  }
  return out.sort((a, b) => b.score - a.score || b.team.created_at.localeCompare(a.team.created_at)).slice(0, limit)
}
