---
'@meridian-ts/esri': patch
---

`esriWayback`: a caller that aborts does not stop the config request for the other callers. Before, each caller that waited for the first request got the `AbortError` of the first caller. A call with a signal that is already aborted always rejects.
