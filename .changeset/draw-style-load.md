---
'@meridian-ts/draw': patch
---

`<Draw>` starts when the map loads a new style at the same time. Before, terra-draw loaded, tried to use the style too early and never started. `@onReady` runs after the start, as before.
