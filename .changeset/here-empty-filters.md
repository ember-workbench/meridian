---
'@meridian-ts/here': patch
---

An empty `countries` or `categories` list filters nothing. Before, `geocoding.autocomplete` and `places.search` gave no results for an empty list.
