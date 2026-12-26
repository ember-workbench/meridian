import Component from '@glimmer/component'
import { toLngLat, type LngLatLike } from '@meridian-ts/core'
import type { Popup as MapLibrePopup, PopupOptions } from 'maplibre-gl'
import { translate } from '../i18n.ts'
import { messages } from '../messages.ts'
import type { MapContext } from '../context.ts'

export interface PopupSignature {
  Args: {
    ctx: MapContext
    lngLat: LngLatLike
    offset?: PopupOptions['offset']
    maxWidth?: string
    /** The accessible name of the popup (a non-modal dialog). Default: "Map popup". */
    label?: string
    /** These apply when the popup is made. */
    anchor?: PopupOptions['anchor']
    className?: string
    closeButton?: boolean
    closeOnClick?: boolean
    closeOnMove?: boolean
    focusAfterOpen?: boolean
    onOpen?: () => void
    /** The user closed the popup. Remove the component from the template in this handler. */
    onClose?: () => void
  }
  Blocks: { default: [] }
}

/** A popup at a coordinate. The block is its content. */
export default class Popup extends Component<PopupSignature> {
  private popup?: MapLibrePopup
  private element = document.createElement('div')

  private mount = (): HTMLElement => {
    if (!this.args.ctx.alive) return this.element
    if (this.popup) this.update(this.popup)
    else this.popup = this.create()
    return this.element
  }

  private create(): MapLibrePopup {
    const { ctx, lngLat, offset, maxWidth } = this.args
    const { anchor, className, closeButton, closeOnClick, closeOnMove, focusAfterOpen } = this.args
    const options: PopupOptions = { offset, maxWidth }
    for (const [name, value] of Object.entries({
      anchor,
      className,
      closeButton,
      closeOnClick,
      closeOnMove,
      focusAfterOpen,
    })) {
      if (value !== undefined) (options as Record<string, unknown>)[name] = value
    }
    const popup = new ctx.lib.Popup(options).setLngLat(toLngLat(lngLat)).setDOMContent(this.element)
    // `addTo` sends `open` at once, in the render. The consumer can set state in its handler,
    // so call it after the render.
    popup.on('open', () => queueMicrotask(() => this.args.onOpen?.()))
    popup.on('close', () => {
      if (!this.removing) this.args.onClose?.()
    })
    popup.addTo(ctx.map)
    // A popup with content and a close button is a non-modal dialog.
    popup.getElement().setAttribute('role', 'dialog')
    popup
      .getElement()
      .setAttribute('aria-label', this.args.label ?? translate(this, messages.popupLabel))
    return popup
  }

  private update(popup: MapLibrePopup) {
    const { lngLat, offset, maxWidth } = this.args
    const [lng, lat] = toLngLat(lngLat)
    const current = popup.getLngLat()
    if (current.lng !== lng || current.lat !== lat) popup.setLngLat([lng, lat])
    if (offset !== undefined) popup.setOffset(offset)
    if (maxWidth !== undefined) popup.setMaxWidth(maxWidth)
    popup
      .getElement()
      ?.setAttribute('aria-label', this.args.label ?? translate(this, messages.popupLabel))
  }

  private removing = false

  override willDestroy() {
    super.willDestroy()
    // The template removed the popup: that is not a close by the user.
    this.removing = true
    this.popup?.remove()
  }

  <template>{{#in-element (this.mount) insertBefore=null}}{{yield}}{{/in-element}}</template>
}
