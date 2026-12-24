---
'@meridian-ts/aws': patch
---

A result with no position does not break the list that contains it: the adapter leaves it out. `places.details` gives a `ProviderError` for a place with no position. Before, each of these gave a `TypeError`.
