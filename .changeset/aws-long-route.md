---
'@meridian-ts/aws': patch
---

`routing.directions` accepts a route with a very long line. Before, more than about 120 000 points in one leg gave a `RangeError`.
