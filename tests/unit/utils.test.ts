import { describe, expect, it } from 'vitest'
import { fmtSize, humanError, ROLES, ROLE_LABELS } from '../../app/utils/types'

describe('humanError', () => {
  it('explains the UKD-only sign-up rule', () => {
    expect(humanError({ message: 'Lanka is only for @ukd.edu.ua accounts' })).toMatch(/ukd\.edu\.ua/)
  })
  it.each([
    ['team is full', 'Команда вже повна.'],
    ['role is not open', 'Ця роль уже зайнята.'],
    ['new row violates row-level security policy for table "applications"', 'Недостатньо прав для цієї дії.'],
    ['duplicate key value violates unique constraint "invites_one_pending"', 'Запрошення цій людині вже надіслано.'],
    ['TypeError: Failed to fetch', 'Немає зв’язку з сервером. Перевір інтернет.'],
  ])('maps "%s"', (raw, text) => {
    expect(humanError({ message: raw })).toBe(text)
  })
  it('passes unknown messages through', () => {
    expect(humanError(new Error('something odd'))).toBe('something odd')
  })
})

describe('fmtSize', () => {
  it('formats kilobytes and megabytes', () => {
    expect(fmtSize(2048)).toBe('2 КБ')
    expect(fmtSize(5 * 1024 * 1024)).toBe('5.0 МБ')
    expect(fmtSize(null)).toBe('')
  })
})

describe('roles', () => {
  it('has a Ukrainian label for every role', () => {
    for (const r of ROLES) expect(ROLE_LABELS[r]).toBeTruthy()
  })
})
