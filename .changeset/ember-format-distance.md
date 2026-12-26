---
'@meridian-ts/ember': patch
---

`formatDistance` rounds before it selects the unit: 999.6 m is `1.0 km` (before: `1000 m`), and 9960 m is `10 km` (before: `10.0 km`).
