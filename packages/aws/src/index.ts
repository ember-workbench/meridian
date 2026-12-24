// Amazon Location Service, the standalone APIs with API key authentication.
// API reference: https://docs.aws.amazon.com/location/latest/APIReference/
// Places v2: API_geoplaces_Geocode.html, API_geoplaces_ReverseGeocode.html,
//   API_geoplaces_Suggest.html, API_geoplaces_SearchText.html, API_geoplaces_SearchNearby.html,
//   API_geoplaces_GetPlace.html
// Routes v2: API_CalculateRoutes.html, API_CalculateIsolines.html, API_CalculateRouteMatrix.html
// Maps v2: API_geomaps_GetStaticMap.html
// Examples: https://docs.aws.amazon.com/location/latest/developerguide/ (the "how to" pages)
import {
  pathSegment,
  createHttp,
  MeridianError,
  ProviderError,
  toLngLat,
  type AdapterOptions,
  type Address,
  type GeocodeOptions,
  type Isochrone,
  type IsochroneOptions,
  type LngLatLike,
  type Place,
  type Provider,
  type Route,
  type RouteLeg,
  type RouteStep,
  type TravelMode,
} from '@meridian-ts/core'

export interface AwsOptions extends AdapterOptions {
  /** An Amazon Location API key. The adapter sends it as the `key` query parameter. */
  apiKey: string
  /** The AWS Region of the key, for example `eu-central-1`. */
  region: string
}

interface AwsAddress {
  Label?: string
  AddressNumber?: string
  Street?: string
  District?: string
  Locality?: string
  PostalCode?: string
  SubRegion?: { Name?: string }
  Region?: { Code?: string; Name?: string }
  Country?: { Code2?: string; Name?: string }
}

interface AwsPlace {
  PlaceId?: string
  Title?: string
  /** `[lng, lat]` */
  Position?: [number, number]
  /** `[west, south, east, north]` */
  MapView?: [number, number, number, number]
  /** Metres. */
  Distance?: number
  Categories?: { Name: string }[]
  Address?: AwsAddress
}

interface AwsSuggestItem {
  Title: string
  SuggestResultItemType: string
  Place?: AwsPlace
}

interface AwsStep {
  Type: string
  /** Metres. */
  Distance?: number
  /** Seconds. */
  Duration: number
  Instruction?: string
  GeometryOffset?: number
}

interface AwsLegDetails {
  Summary?: { Overview?: { Distance: number; Duration: number } }
  TravelSteps?: AwsStep[]
}

interface AwsLeg {
  Geometry?: { LineString?: [number, number][] }
  VehicleLegDetails?: AwsLegDetails
  PedestrianLegDetails?: AwsLegDetails
  FerryLegDetails?: AwsLegDetails
}

interface AwsRoute {
  Summary?: { Distance?: number; Duration?: number }
  Legs: AwsLeg[]
}

interface AwsIsoline {
  /** Seconds. */
  TimeThreshold?: number
  /** Metres. */
  DistanceThreshold?: number
  Geometries: { Polygon?: number[][][] }[]
}

type AwsMatrixEntry = { Distance: number; Duration: number; Error?: string }

function placeAddress(a: AwsAddress): Address {
  return {
    houseNumber: a.AddressNumber,
    street: a.Street,
    district: a.District,
    city: a.Locality,
    county: a.SubRegion?.Name,
    region: a.Region?.Name,
    regionCode: a.Region?.Code,
    postcode: a.PostalCode,
    country: a.Country?.Name,
    countryCode: a.Country?.Code2,
  }
}

function placeText({ Title, Address }: AwsPlace): Pick<Place, 'name' | 'label'> {
  const name = Title ?? Address?.Label ?? ''
  return { name, label: Address?.Label ?? name }
}

function toPlace(item: AwsPlace, raw: unknown = item): Place {
  const [lng, lat] = item.Position!
  const place: Place = {
    id: item.PlaceId ?? `${lng},${lat}`,
    ...placeText(item),
    location: { lat, lng },
    address: placeAddress(item.Address ?? {}),
    raw,
  }
  if (item.MapView) place.bbox = item.MapView
  if (item.Categories) place.categories = item.Categories.map(category => category.Name)
  if (item.Distance !== undefined) place.distance = item.Distance
  return place
}

// Amazon Location has no bicycle mode. `Scooter` is a motor vehicle, so it is not a replacement.
function travelMode(mode: TravelMode = 'drive'): string {
  if (mode === 'bike') throw new MeridianError('aws has no travel mode for "bike"')
  return mode === 'walk' ? 'Pedestrian' : 'Car'
}

const sum = (values: number[]) => values.reduce((total, value) => total + value, 0)

function toStep(step: AwsStep, line: [number, number][]): RouteStep {
  const start = step.GeometryOffset === undefined ? undefined : line[step.GeometryOffset]
  return {
    // The API gives `Instruction` only when the request has `TravelStepInstructions`.
    instruction: step.Instruction ?? '',
    distance: step.Distance ?? 0,
    duration: step.Duration,
    maneuver: step.Type,
    ...(start && { location: { lat: start[1], lng: start[0] } }),
  }
}

function toLeg(leg: AwsLeg, line: [number, number][]): RouteLeg {
  const details = leg.VehicleLegDetails ?? leg.PedestrianLegDetails ?? leg.FerryLegDetails
  const steps = (details?.TravelSteps ?? []).map(step => toStep(step, line))
  const overview = details?.Summary?.Overview
  return {
    distance: overview?.Distance ?? sum(steps.map(step => step.distance)),
    duration: overview?.Duration ?? sum(steps.map(step => step.duration)),
    steps,
  }
}

function toRoute(route: AwsRoute): Route {
  const coordinates: [number, number][] = []
  const legs = route.Legs.map(leg => {
    const line = leg.Geometry?.LineString ?? []
    // Not `push(...line)`: a very long line has more points than a call can have arguments.
    for (const position of line) coordinates.push(position)
    return toLeg(leg, line)
  })
  return {
    geometry: { type: 'LineString', coordinates },
    distance: route.Summary?.Distance ?? sum(legs.map(leg => leg.distance)),
    duration: route.Summary?.Duration ?? sum(legs.map(leg => leg.duration)),
    legs,
    raw: route,
  }
}

/** The API accepts thresholds of one type only. `minutes` has priority. */
function thresholds({ minutes, meters }: IsochroneOptions) {
  if (minutes?.length) return { Time: minutes.map(value => value * 60) }
  if (meters?.length) return { Distance: meters }
  throw new MeridianError('aws routing.isochrone needs `minutes` or `meters`')
}

function toIsochrone(isoline: AwsIsoline): Isochrone {
  const polygons = isoline.Geometries.map(shape => shape.Polygon ?? [])
  return {
    type: 'Feature',
    geometry:
      polygons.length === 1
        ? { type: 'Polygon', coordinates: polygons[0]! }
        : { type: 'MultiPolygon', coordinates: polygons },
    properties:
      isoline.TimeThreshold !== undefined
        ? { value: isoline.TimeThreshold / 60, metric: 'time' }
        : { value: isoline.DistanceThreshold ?? 0, metric: 'distance' },
  }
}

const position = (lngLat: LngLatLike | undefined) => lngLat && toLngLat(lngLat)
const countries = (codes?: string[]) =>
  codes?.length ? { IncludeCountries: codes.map(code => code.toUpperCase()) } : undefined

/** The area of a request. The API accepts only one of `BiasPosition` and `Filter.BoundingBox`. */
function searchArea(o: GeocodeOptions) {
  const filter = { ...(o.bbox && { BoundingBox: o.bbox }), ...countries(o.countries) }
  return {
    BiasPosition: o.bbox ? undefined : position(o.proximity),
    Filter: Object.keys(filter).length ? filter : undefined,
  }
}

/**
 * The Amazon Location Service adapter: geocoding, places, routing and static maps.
 *
 * `geocoding.autocomplete` uses the Suggest API with the `Core` feature, because the Autocomplete
 * API gives no position. It gives the `Place` suggestions, and not the `Query` suggestions.
 *
 * With a proxy `baseUrl`, each service keeps a path prefix: `/places/v2/…`, `/routes/v2/…` and
 * `/maps/v2/…`.
 */
export function aws(options: AwsOptions): Provider {
  const { apiKey, region, baseUrl, fetch } = options
  // The region is part of the host name of each request.
  if (!/^[a-z0-9-]+$/.test(region)) {
    throw new MeridianError(`not a valid AWS region: ${JSON.stringify(region)}`)
  }
  const client = (service: 'places' | 'routes' | 'maps') =>
    createHttp({
      provider: 'aws',
      defaultBaseUrl: `https://${service}.geo.${region}.amazonaws.com`,
      key: { param: 'key', value: apiKey },
      options: {
        fetch,
        ...(baseUrl !== undefined && { baseUrl: `${baseUrl.replace(/\/+$/, '')}/${service}` }),
      },
    })
  const places = client('places')
  const routes = client('routes')
  const maps = client('maps')

  const list = async (path: string, body: object, signal?: AbortSignal): Promise<Place[]> => {
    const response = await places.post<{ ResultItems?: AwsPlace[] }>(path, body, undefined, {
      signal,
    })
    // `Position` is optional, and a `Place` needs a location.
    return (response.ResultItems ?? []).filter(item => item.Position).map(item => toPlace(item))
  }

  return {
    name: 'aws',
    geocoding: {
      // The Geocode API has no bounding box filter, so `bbox` has no effect.
      forward: async (query, o = {}) => {
        const body = {
          QueryText: query,
          MaxResults: o.limit,
          Language: o.language,
          BiasPosition: position(o.proximity),
          Filter: countries(o.countries),
        }
        return list('/v2/geocode', body, o.signal)
      },
      reverse: async (lngLat, o = {}) => {
        const body = { QueryPosition: toLngLat(lngLat), MaxResults: o.limit, Language: o.language }
        return list('/v2/reverse-geocode', body, o.signal)
      },
      autocomplete: async (text, o = {}) => {
        const body = {
          QueryText: text,
          MaxResults: o.limit,
          Language: o.language,
          ...searchArea(o),
          // Without `Core`, a suggestion has only an id and a title.
          AdditionalFeatures: ['Core'],
        }
        const response = await places.post<{ ResultItems?: AwsSuggestItem[] }>(
          '/v2/suggest',
          body,
          undefined,
          o,
        )
        return (response.ResultItems ?? [])
          .filter(item => item.Place?.Position)
          .map(item => toPlace({ ...item.Place, Title: item.Title }, item))
      },
    },
    places: {
      // The SearchText API has no category filter, so `categories` has no effect.
      search: async (text, o = {}) => {
        if (!o.bbox && !o.proximity) {
          throw new MeridianError('aws places.search needs `proximity` or `bbox`')
        }
        const body = {
          QueryText: text,
          MaxResults: o.limit,
          Language: o.language,
          ...searchArea(o),
        }
        return list('/v2/search-text', body, o.signal)
      },
      nearby: async (lngLat, o = {}) => {
        const body = {
          QueryPosition: toLngLat(lngLat),
          QueryRadius: o.radius,
          MaxResults: o.limit,
          Language: o.language,
          Filter: o.categories?.length ? { IncludeCategories: o.categories } : undefined,
        }
        return list('/v2/search-nearby', body, o.signal)
      },
      details: async (id, o = {}) => {
        const path = `/v2/place/${pathSegment(id)}`
        const place = await places.get<AwsPlace>(path, { language: o.language }, o)
        if (!place.Position) {
          throw new ProviderError('aws', 200, place, 'aws gave a place with no position')
        }
        return toPlace(place)
      },
    },
    routing: {
      directions: async (waypoints, o = {}) => {
        const points = waypoints.map(toLngLat)
        const body = {
          Origin: points[0],
          Destination: points.at(-1),
          Waypoints:
            points.length > 2 ? points.slice(1, -1).map(Position => ({ Position })) : undefined,
          TravelMode: travelMode(o.mode),
          MaxAlternatives: o.alternatives ? 2 : undefined,
          Languages: o.language ? [o.language] : undefined,
          // `Simple` gives a list of `[lng, lat]` positions, and not a flexible polyline.
          LegGeometryFormat: 'Simple',
          LegAdditionalFeatures: ['Summary', 'TravelStepInstructions'],
        }
        const response = await routes.post<{ Routes?: AwsRoute[] }>(
          '/v2/routes',
          body,
          undefined,
          o,
        )
        return (response.Routes ?? []).map(toRoute)
      },
      isochrone: async (lngLat, o = {}) => {
        const Thresholds = thresholds(o)
        const body = {
          Origin: toLngLat(lngLat),
          Thresholds,
          TravelMode: travelMode(o.mode),
          IsolineGeometryFormat: 'Simple',
        }
        const response = await routes.post<{ Isolines?: AwsIsoline[] }>(
          '/v2/isolines',
          body,
          undefined,
          o,
        )
        return (response.Isolines ?? []).map(toIsochrone)
      },
      matrix: async (origins, destinations, o = {}) => {
        const body = {
          Origins: origins.map(origin => ({ Position: toLngLat(origin) })),
          Destinations: destinations.map(destination => ({ Position: toLngLat(destination) })),
          TravelMode: travelMode(o.mode),
          RoutingBoundary: { Unbounded: true },
        }
        const response = await routes.post<{ RouteMatrix: AwsMatrixEntry[][] }>(
          '/v2/route-matrix',
          body,
          undefined,
          o,
        )
        const table = (pick: (entry: AwsMatrixEntry) => number) =>
          response.RouteMatrix.map(row => row.map(entry => (entry.Error ? null : pick(entry))))
        return {
          durations: table(entry => entry.Duration),
          distances: table(entry => entry.Distance),
          raw: response,
        }
      },
    },
    staticMap: {
      // `style` is `Standard` or `Satellite`. Each marker is a `point` of the compact overlay.
      url: o =>
        maps.url(`/v2/static/map${o.scale === 2 ? '@2x' : ''}`, {
          style: o.style,
          width: o.width,
          height: o.height,
          zoom: o.zoom,
          center: toLngLat(o.center).join(','),
          'compact-overlay': o.markers
            ?.map(marker => `point:${toLngLat(marker).join(',')}`)
            .join('|'),
        }),
    },
  }
}
