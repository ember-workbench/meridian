---
'@meridian-ts/here': patch
---

`geocoding.forward` accepts a `bbox` that crosses the 180th meridian. Before, it gave no results for such a `bbox`.
