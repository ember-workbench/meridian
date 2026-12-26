import type { Message } from './message-format.ts'

/**
 * Each string that `@meridian-ts/ember` shows or announces itself, in English, for a translation
 * catalog (the msgid contract). An app translates them with a `translator:main`. An argument
 * (`@label`, `@listLabel`, `aria-label`) still wins over the translator.
 */
export const messages = {
  directionsStepsLabel: { id: 'meridian.directions-steps.label', message: 'Route steps' },
  geocoderControlLabel: { id: 'meridian.geocoder-control.label', message: 'Search places' },
  placeAutocompleteListLabel: {
    id: 'meridian.place-autocomplete.listLabel',
    message: 'Places',
    description: 'The name of the list of places under a search box.',
  },
  popupLabel: { id: 'meridian.popup.label', message: 'Map popup' },
} satisfies Record<string, Message>
