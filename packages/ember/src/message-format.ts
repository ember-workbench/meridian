// The two types of the msgid contract and its English formatter. A library does not depend on
// `msgid` at runtime: it declares the types (structurally the same) and formats English itself.
// tests/message-format.test.ts compares `format` with the reference `format` of msgid.

/** A built-in string: the "Map popup" of a popup. `messages` has each one. */
export interface Message {
  /** Stable key, `meridian.<component>.<name>`: `meridian.popup.label`. */
  id: string
  /** English text, and the gettext msgid. Placeholders are `{name}`. */
  message: string
  /** English plural, and the gettext msgid_plural. Chosen by `values.count`. */
  plural?: string
  /** gettext msgctxt, to tell apart equal English strings with different meanings. */
  context?: string
  /** A note for translators (gettext `#.` comment, ICU description). */
  description?: string
}

/**
 * What translates the built-in strings, registered as `translator:main`:
 *
 *   owner.register('translator:main', translator, { instantiate: false })
 */
export interface Translator {
  /** BCP 47 locale. Make it tracked, so a locale change renders again. */
  readonly locale: string
  /** The translated, interpolated string. Falls back to English itself when it has none. */
  t(message: Message, values?: Record<string, unknown>): string
}

/**
 * A message in English: `plural` when `values.count` is a number (not NaN) that English does
 * not call one, with each `{name}` replaced by `String(values[name])`. An unknown placeholder
 * stays as written.
 */
export function format(message: Message, values: Record<string, unknown> = {}): string {
  const { count } = values
  const text =
    message.plural !== undefined &&
    typeof count === 'number' &&
    !Number.isNaN(count) &&
    new Intl.PluralRules('en').select(count) !== 'one'
      ? message.plural
      : message.message
  return text.replace(/\{(\w+)\}/g, (placeholder, name: string) =>
    Object.hasOwn(values, name) ? String(values[name]) : placeholder,
  )
}
