---
'@meridian-ts/google': patch
---

An empty `countries` list filters nothing. Before, `geocoding.forward` and `places.search` gave no results for an empty list.
