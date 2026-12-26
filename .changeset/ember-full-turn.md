---
'@meridian-ts/ember': patch
---

A controlled `<MeridianMap>` accepts an angle that MapLibre gives back in a different form: a bearing of 270 (-90) or a longitude of 190 (-170). Before, such a `@viewState` stopped each camera animation at its first frame.
