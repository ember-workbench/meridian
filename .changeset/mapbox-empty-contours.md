---
'@meridian-ts/mapbox': patch
---

`routing.isochrone` ignores an empty `minutes` or `meters` list. Before, it sent a request with no contours for the empty list.
