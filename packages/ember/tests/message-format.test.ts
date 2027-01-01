import { describe, expect, it } from 'vitest'
import { format as reference } from 'msgid'
import { format } from '../src/message-format.ts'
import { messages } from '../src/messages.ts'

describe('format', () => {
  for (const [key, message] of Object.entries(messages)) {
    it(`gives the same English as msgid for ${key}`, () => {
      expect(format(message)).toBe(reference(message))
      expect(format(message, { count: 2 })).toBe(reference(message, { count: 2 }))
    })
  }

  const steps = { id: 'test.steps', message: '{count} step', plural: '{count} steps' }

  it('chooses the plural as msgid does', () => {
    for (const count of [0, 1, 2, 1.5]) {
      expect(format(steps, { count })).toBe(reference(steps, { count }))
    }
  })

  it('uses the singular for a NaN count', () => {
    expect(format(steps, { count: Number.NaN })).toBe('NaN step')
  })

  it('uses the singular without a count that is a number', () => {
    for (const values of [undefined, {}, { count: '2' }]) {
      expect(format(steps, values)).toBe(reference(steps, values))
    }
    expect(format(steps, { count: '2' })).toBe('2 step')
  })

  it('keeps an unknown placeholder as written', () => {
    expect(format({ id: 'test.to', message: 'To {place}' })).toBe('To {place}')
  })
})
