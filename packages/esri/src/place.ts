// The places of the ArcGIS geocoding service and Places service. `index.ts` has the sources.
import { ProviderError, type Place } from '@meridian-ts/core'

/** The fields of a geocode result. `findAddressCandidates` and `reverseGeocode` use them. */
export interface EsriAttributes {
  MatchID?: string
  LongLabel?: string
  ShortLabel?: string
  Match_addr?: string
  PlaceName?: string
  Type?: string
  AddNum?: string
  /** `findAddressCandidates`: the street address, with the number. */
  StAddr?: string
  /** `reverseGeocode`: the street address, with the number. */
  Address?: string
  Nbrhd?: string
  Neighborhood?: string
  District?: string
  City?: string
  Subregion?: string
  Region?: string
  RegionAbbr?: string
  Postal?: string
  CntryName?: string
}

export interface EsriPoint {
  x: number
  y: number
}

export interface EsriCandidate {
  address: string
  location: EsriPoint
  attributes: EsriAttributes
  extent?: { xmin: number; ymin: number; xmax: number; ymax: number }
}

export interface EsriPlace {
  placeId: string
  name?: string
  location?: EsriPoint
  categories?: { label: string }[]
  /** Metres. Only `near-point` gives it. */
  distance?: number
  /** Only `/places/{placeId}` gives it. A part with no data is `null` or `{}`. */
  address?: Record<string, unknown>
}

/** ArcGIS gives `""`, `null` or `{}` for a field with no data. */
const text = (value: unknown) =>
  typeof value === 'number' ? String(value) : typeof value === 'string' && value ? value : undefined

/** The first value of `values` that has data. */
const firstText = (...values: unknown[]) => values.map(text).find(Boolean)

interface GeocodeInput {
  attributes: EsriAttributes
  point: EsriPoint
  raw: unknown
  matched?: string
  extent?: EsriCandidate['extent']
}

/** The street without its number, which is usually first or last. */
function withoutNumber(street: string, number: string): string {
  // `replace` removes the first match, and a street name can have the same digits.
  if (street.endsWith(` ${number}`) && !street.startsWith(`${number} `)) {
    return street.slice(0, -number.length).trim()
  }
  return street.replace(number, '').trim()
}

function geocodeAddress(a: EsriAttributes): Place['address'] {
  const number = text(a.AddNum)
  const street = firstText(a.StAddr, a.Address)
  return {
    houseNumber: number,
    street: text(number && street ? withoutNumber(street, number) : street),
    district: firstText(a.Nbrhd, a.Neighborhood, a.District),
    city: text(a.City),
    county: text(a.Subregion),
    region: text(a.Region),
    regionCode: text(a.RegionAbbr),
    postcode: text(a.Postal),
    // The service gives an alpha-3 country code, so `countryCode` has no value.
    country: text(a.CntryName),
  }
}

const geocodeLabel = (a: EsriAttributes, matched?: string) =>
  text(a.LongLabel) ?? matched ?? text(a.Match_addr)

export function fromGeocode({ attributes: a, point, raw, matched, extent }: GeocodeInput): Place {
  const fallback = `${point.x},${point.y}`
  const label = geocodeLabel(a, matched) ?? fallback
  const place: Place = {
    id: text(a.MatchID) ?? fallback,
    name: firstText(a.PlaceName, a.ShortLabel) ?? label,
    label,
    location: { lat: point.y, lng: point.x },
    address: geocodeAddress(a),
    raw,
  }
  if (extent) place.bbox = [extent.xmin, extent.ymin, extent.xmax, extent.ymax]
  if (text(a.Type)) place.categories = [a.Type!]
  return place
}

const alpha2 = (country: string | undefined) =>
  country && /^[A-Za-z]{2}$/.test(country) ? country.toUpperCase() : undefined

function placeAddress(a: Record<string, unknown>): Place['address'] {
  return {
    street: text(a.streetAddress),
    city: text(a.locality),
    region: text(a.region),
    postcode: text(a.postcode),
    countryCode: alpha2(text(a.country)),
  }
}

/** The name and the address in one line, else the id. */
function placeLabel(name: string, item: EsriPlace): string {
  const a = item.address ?? {}
  const parts = [name, a.streetAddress, a.locality, a.region, a.postcode].map(text)
  return parts.filter(Boolean).join(', ') || item.placeId
}

export function fromPlace(item: EsriPlace, raw: unknown): Place {
  if (!item.location)
    throw new ProviderError('esri', 200, raw, 'esri gave a place with no location')
  const name = item.name ?? ''
  const place: Place = {
    id: item.placeId,
    name,
    label: placeLabel(name, item),
    location: { lat: item.location.y, lng: item.location.x },
    raw,
  }
  if (item.address) place.address = placeAddress(item.address)
  if (item.categories) place.categories = item.categories.map(category => category.label)
  if (item.distance !== undefined) place.distance = item.distance
  return place
}
