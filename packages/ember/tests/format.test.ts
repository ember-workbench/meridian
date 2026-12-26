import { describe, expect, it } from 'vitest'
import { formatDistance, formatDuration } from '../src/format.ts'

describe('formatDistance', () => {
  it.each([
    [0, '0 m'],
    [234.4, '234 m'],
    [999.4, '999 m'],
    [999.6, '1.0 km'],
    [1234, '1.2 km'],
    [9949, '9.9 km'],
    [9960, '10 km'],
    [23456, '23 km'],
  ])('changes %s into %s', (metres, text) => {
    expect(formatDistance(metres)).toBe(text)
  })
})

describe('formatDuration', () => {
  it.each([
    [0, '1 min'],
    [600, '10 min'],
    [3599, '1 h'],
    [5400, '1 h 30 min'],
  ])('changes %s into %s', (seconds, text) => {
    expect(formatDuration(seconds)).toBe(text)
  })
})
