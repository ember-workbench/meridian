---
'@meridian-ts/here': patch
---

`routing.directions` accepts a route with a very long line. Before, more than about 120 000 points in one section gave a `RangeError`.
