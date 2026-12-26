import Component from '@glimmer/component'
import { toLngLat, type LngLatLike } from '@meridian-ts/core'
import type { Marker as MapLibreMarker, MarkerOptions, PointLike } from 'maplibre-gl'
import type { MapContext } from '../context.ts'

type MarkerEvent = { target: MapLibreMarker; lngLat: { lat: number; lng: number } }

export interface MarkerSignature {
  Args: {
    ctx: MapContext
    lngLat: LngLatLike
    draggable?: boolean
    offset?: PointLike
    rotation?: number
    opacity?: string
    /** These apply when the marker is made. */
    anchor?: MarkerOptions['anchor']
    color?: string
    scale?: number
    className?: string
    rotationAlignment?: MarkerOptions['rotationAlignment']
    pitchAlignment?: MarkerOptions['pitchAlignment']
    onClick?: (event: MouseEvent) => void
    onDragStart?: (event: MarkerEvent) => void
    onDrag?: (event: MarkerEvent) => void
    onDragEnd?: (event: MarkerEvent) => void
  }
  Blocks: {
    /** The content of the marker. With no block, MapLibre draws its default pin. */
    default: []
  }
}

/** A marker at a coordinate. The block, if there is one, is the marker. */
export default class Marker extends Component<MarkerSignature> {
  private marker?: MapLibreMarker
  private element?: HTMLElement

  /** Makes the marker on first call. Gives the element that the block renders into. */
  private mount = (hasBlock: boolean): HTMLElement | undefined => {
    if (!this.args.ctx.alive) return this.element
    if (this.marker) this.update(this.marker)
    else this.marker = this.create(hasBlock)
    return this.element
  }

  private create(hasBlock: boolean): MapLibreMarker {
    const { ctx, lngLat, draggable, offset, rotation, opacity } = this.args
    const { anchor, color, scale, className, rotationAlignment, pitchAlignment } = this.args
    if (hasBlock) this.element = document.createElement('div')
    const options: MarkerOptions = { element: this.element, draggable, offset, rotation, opacity }
    Object.assign(
      options,
      defined({ anchor, color, scale, className, rotationAlignment, pitchAlignment }),
    )
    const marker = new ctx.lib.Marker(options).setLngLat(toLngLat(lngLat)).addTo(ctx.map)
    for (const [event, arg] of [
      ['dragstart', 'onDragStart'],
      ['drag', 'onDrag'],
      ['dragend', 'onDragEnd'],
    ] as const) {
      marker.on(event, () => {
        const { lat, lng } = marker.getLngLat()
        this.args[arg]?.({ target: marker, lngLat: { lat, lng } })
      })
    }
    marker.getElement().addEventListener('click', event => {
      if (!this.args.onClick) return
      // The marker is in the map element. Without this, the click is also a click on the
      // map: `@onClick` of the map runs, and an open popup closes.
      event.stopPropagation()
      this.args.onClick(event)
    })
    return marker
  }

  private update(marker: MapLibreMarker) {
    const { lngLat, draggable, offset, rotation, opacity } = this.args
    const [lng, lat] = toLngLat(lngLat)
    const current = marker.getLngLat()
    if (current.lng !== lng || current.lat !== lat) marker.setLngLat([lng, lat])
    if (marker.isDraggable() !== !!draggable) marker.setDraggable(!!draggable)
    if (offset !== undefined) marker.setOffset(offset)
    if (rotation !== undefined && marker.getRotation() !== rotation) marker.setRotation(rotation)
    if (opacity !== undefined) marker.setOpacity(opacity)
  }

  override willDestroy() {
    super.willDestroy()
    this.marker?.remove()
  }

  <template>
    {{#let (this.mount (has-block)) as |element|}}
      {{#if element}}
        {{#in-element element insertBefore=null}}{{yield}}{{/in-element}}
      {{/if}}
    {{/let}}
  </template>
}

function defined<T extends object>(values: T): Partial<T> {
  return Object.fromEntries(
    Object.entries(values).filter(([, value]) => value !== undefined),
  ) as Partial<T>
}
