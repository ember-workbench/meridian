---
'@meridian-ts/ember': patch
---

The cursor of the map comes back when a `<map.Layer>` with `@cursor` goes away under the pointer, or when the pointer leaves a layer that lost its `@cursor`. Before, the cursor of the layer stayed. When the pointer is also on a different layer with `@cursor`, the cursor of that layer comes back.
