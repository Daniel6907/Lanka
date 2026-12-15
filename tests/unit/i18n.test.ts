import { describe, it, expect } from 'vitest'
import { translate } from '../../app/utils/i18n'

describe('translate', () => {
  it('exact strings keep surrounding spaces', () => {
    expect(translate(' Команди ')).toBe(' Teams ')
  })
  it('patterns with numbers and nested groups', () => {
    expect(translate('Знайдено: 12')).toBe('Found: 12')
    expect(translate('Учасники (3)')).toBe('Members (3)')
    expect(translate('Нова заявка в «Lanka»')).toBe('New application to «Lanka»')
  })
  it('leaves English and unknown text alone', () => {
    expect(translate('Lanka')).toBeNull()
    expect(translate('якийсь текст користувача')).toBeNull()
  })
})
