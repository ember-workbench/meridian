---
'@meridian-ts/draw': patch
---

The yielded `clear` and `remove` work while the map loads a new style. Before, they threw `Terra Draw is not enabled`, and the features came back after the load. `remove` uses the newest `@features`, also when they came during the load or when `<Draw>` rendered during the load. The removed features do not come back, with or without `@onChange`.
