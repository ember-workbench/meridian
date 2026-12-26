# Fixtures

Each fixture is a response example from the ArcGIS REST documentation
(`https://developers.arcgis.com/rest/`).

| Fixture                        | Source page                                               | Notes                      |
| ------------------------------ | --------------------------------------------------------- | -------------------------- |
| `find-address-candidates.json` | `geocode/find-address-candidates/`, first example         | Verbatim.                  |
| `reverse-geocode.json`         | `geocode/reverse-geocode/`, first example                 | Verbatim.                  |
| `near-point.json`              | `places/near-point-get/`                                  | Verbatim.                  |
| `within-extent.json`           | `places/within-extent-get/`                               | Verbatim.                  |
| `place.json`                   | `places/place-id-get/`                                    | Verbatim.                  |
| `elevation.json`               | `elevation/elevation-at-many-points-post/`, first example | Verbatim.                  |
| `od-cost-matrix.json`          | `routing/travelCostMatrix-service-direct/`, the example   | Verbatim.                  |
| `route.json`                   | `routing/service-requests/`, the routing response         | Without the `//` comments. |
| `service-area.json`            | `routing/serviceArea-service-direct/`, the example        | **Changed.** See below.    |
| `empty-candidates.json`        | The response syntax of `findAddressCandidates`            | **Assembled.**             |
| `empty-places.json`            | The response schema of `near-point`                       | **Assembled.**             |
| `empty-reverse.json`           | None                                                      | **Assembled.** See below.  |
| `error.json`                   | The error syntax of `findAddressCandidates`               | **Assembled.**             |

## Notes

- `route.json`: the documentation example is abbreviated, and its comments are not JSON. The
  request of the example uses the default length unit (miles) for the directions. The adapter
  requests metres, so the test reads each step `length` as metres.
- `service-area.json`: the documentation example uses `outSR=102100` (Web Mercator), and each
  ring has only two points. The adapter uses the default WGS84 output, so the fixture has the
  same points in WGS84 and `spatialReference` 4326. All other values have no change.
- `empty-reverse.json`: the documentation has no example of `reverseGeocode` with no result.
  The fixture is `{}`: the adapter gives `[]` for a body with no `address`. If the service gives
  an `error` object for a point with no address, the adapter gives a `ProviderError`.
- `error.json`: the documentation gives `{ "error": { "code", "message", "details" } }`. The
  code `498` and the message are example values.

## Wayback fixtures

The fixtures in `wayback/` are live recordings, made on 2026-12-07 with no key. The Wayback
endpoints have no documentation page. The requests are the requests of
[Esri wayback-core](https://github.com/Esri/wayback-core).

| Fixture               | Request                                                                                                       | Notes                                                         |
| --------------------- | ------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------- |
| `config.json`         | `https://s3-us-west-2.amazonaws.com/config.maptiles.arcgis.com/waybackconfig.json`                            | **Trimmed.** 8 of the 199 releases, 2026-02-26 to 2026-11-18. |
| `tilemap-{n}.json`    | `https://wayback.maptiles.arcgis.com/arcgis/rest/services/World_Imagery/MapServer/tilemap/{n}/16/26167/11433` | Verbatim. The tile of 34.056, -117.196 (Redlands, CA).        |
| `tilemap-ocean.json`  | The same, release 3692, tile `16/32768/7281` (0, -140)                                                        | Verbatim. `data` is `[0]`.                                    |
| `metadata.json`       | `World_Imagery_Metadata_2026_r11/MapServer/7/query` at 34.056, -117.196                                       | Verbatim.                                                     |
| `metadata-empty.json` | The same query at 0, -140                                                                                     | Verbatim. `features` is `[]`.                                 |

The trimmed config keeps the values of each release. The release numbers in it are not in date
order (3692 is the newest release).
