---
'@meridian-ts/ember': minor
'@meridian-ts/test-support': minor
---

The built-in strings of `@meridian-ts/ember` go through msgid. The names "Route steps", "Search places", "Places" and "Map popup" are messages in `@meridian-ts/ember/messages` (`{ id, message }`). Register a `translator:main` in the app to translate them: `owner.register('translator:main', translator, { instantiate: false })`. Without a translator, the strings stay in English. An argument (`@label`, `@listLabel`, `aria-label`) still wins over the translator.

`PlaceAutocompleteHarness.listLabel()` reads the name of the list of places.
