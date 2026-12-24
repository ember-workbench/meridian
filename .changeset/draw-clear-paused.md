---
'@meridian-ts/draw': patch
---

The yielded `clear` and `remove` work while the map loads a new style. Before, they threw `Terra Draw is not enabled`, and the features came back after the load.
