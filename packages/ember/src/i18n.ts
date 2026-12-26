import Helper from '@ember/component/helper'
import { getOwner } from '@ember/owner'
import { format, type Message, type Translator } from './message-format.ts'

/** A message in the language of the app: its `translator:main`, or English without one. */
export function translate(
  context: object,
  message: Message,
  values?: Record<string, unknown>,
): string {
  const translator = getOwner(context)?.lookup('translator:main') as Translator | undefined
  return translator?.t(message, values) ?? format(message, values)
}

interface TSignature {
  Args: { Positional: [Message, Record<string, unknown>?] }
  Return: string
}

/** `translate` for a template: `{{t messages.popupLabel}}`. */
export class t extends Helper<TSignature> {
  compute([message, values]: TSignature['Args']['Positional']): string {
    return translate(this, message, values)
  }
}
