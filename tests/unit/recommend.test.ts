import { describe, expect, it } from 'vitest'
import { recommendTeams } from '../../app/utils/recommend'
import type { Profile, Team } from '../../app/utils/types'

const me = { id: 'me', team_role: 'Backend', skills: ['Node.js', 'PostgreSQL'] } as unknown as Profile
const NOW = Date.parse('2026-12-15')
let id = 0
const team = (p: Partial<Team>): Team => ({
  id: ++id, assignment_id: null, title: 't', description: '', discipline: '', stack: [], open_roles: [], max_size: null,
  deadline: null, status: 'recruiting', owner_id: 'x', updated_at: '', created_at: '2026-12-01', completed_at: null,
  summary: '', result_url: null, ...p,
})

describe('recommendTeams', () => {
  it('puts a team looking for my role with my stack first', () => {
    const a = team({ open_roles: ['Backend'], stack: ['NodeJS', 'postgresql'] })
    const b = team({ open_roles: ['Backend'], stack: ['Go'] })
    const c = team({ open_roles: ['QA'], stack: ['Node.js'] })
    const r = recommendTeams(me, [c, b, a], new Set(), NOW)
    expect(r.map(x => x.team.id)).toEqual([a.id, b.id])
    expect(r[0]!.reasons[0]).toBe('шукають Backend')
  })
  it('skips my own teams, closed, finished, assignment and overdue teams', () => {
    const mine = team({ open_roles: ['Backend'] })
    const list = [
      mine,
      team({ open_roles: ['Backend'], status: 'closed' }),
      team({ open_roles: ['Backend'], status: 'done' }),
      team({ open_roles: ['Backend'], assignment_id: 7 }),
      team({ open_roles: ['Backend'], deadline: '2026-12-01' }),
    ]
    expect(recommendTeams(me, list, new Set([mine.id]), NOW)).toEqual([])
  })
  it('returns at most the limit', () => {
    const list = Array.from({ length: 6 }, () => team({ open_roles: ['Backend'] }))
    expect(recommendTeams(me, list, new Set(), NOW)).toHaveLength(3)
  })
})
