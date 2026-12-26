import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { array } from '@ember/helper'
import { htmlSafe } from '@ember/template'
import type { Place, Route } from '@meridian-ts/core'
import { DirectionsSteps, PlaceAutocomplete } from '@meridian-ts/ember'
import { Checkbox, Input, Label, Slider } from '@ember-joinery/ember'

// The dark and the light values of `theme.css`, for a parent element.
const DARK =
  '--meridian-surface: #1f2933; --meridian-text: #f5f7fa; --meridian-muted: #cbd2d9; ' +
  '--meridian-border: #52606d; --meridian-accent-surface: #2b3a55; background: #12171d; '
const LIGHT =
  '--meridian-surface: #ffffff; --meridian-text: #1f2933; --meridian-muted: #616e7c; ' +
  '--meridian-border: #cbd2d9; --meridian-accent-surface: #e8f0fe; background: #ffffff; '

const PLACES: Place[] = ['Stanley Park', 'Stanley Park Seawall', 'Stanley Park Pavilion'].map(
  name => ({
    id: name,
    name,
    label: `${name}, Vancouver`,
    location: { lat: 49.3, lng: -123.14 },
    raw: null,
  }),
)
// The accessible name of the thumb of a slider.
const thumbLabel = (name: string) => () => name

const search = async (text: string) =>
  PLACES.filter(place => place.label.toLowerCase().includes(text.toLowerCase()))

const step = (instruction: string, distance: number) => ({ instruction, distance, duration: 60 })
const ROUTE: Route = {
  geometry: { type: 'LineString', coordinates: [] },
  distance: 1250,
  duration: 300,
  legs: [
    {
      distance: 1250,
      duration: 300,
      steps: [
        step('Go west on Robson Street.', 450),
        step('Turn right onto Denman Street.', 600),
        step('Your destination is on the left.', 200),
      ],
    },
  ],
  raw: null,
}

export default class ThemeExample extends Component {
  @tracked accent = '#0f766e'
  @tracked radius = 8
  @tracked width = 18
  @tracked dark = true

  setAccent = (event: Event) => (this.accent = (event.target as HTMLInputElement).value)
  setRadius = ([radius]: number[]) => (this.radius = radius ?? this.radius)
  setWidth = ([width]: number[]) => (this.width = width ?? this.width)
  toggleDark = () => (this.dark = !this.dark)
  noop = () => {}

  // A custom property on a parent element changes the look of the components in it.
  get style() {
    return htmlSafe(
      `--meridian-accent: ${this.accent}; --meridian-radius: ${this.radius}px; ` +
        `--meridian-width: ${this.width}rem; ${this.dark ? DARK : LIGHT}` +
        'min-height: 22rem; padding: 0.9rem',
    )
  }

  <template>
    <div class="panel">
      <Label>Accent
        <Input type="color" value={{this.accent}} {{on "input" this.setAccent}} /></Label>
      <Label>Radius
        <Slider
          @min={{0}}
          @max={{20}}
          @value={{array this.radius}}
          @onValueChange={{this.setRadius}}
          @getThumbLabel={{thumbLabel "Radius"}}
          style="width: 8rem"
        />
      </Label>
      <Label>Width
        <Slider
          @min={{12}}
          @max={{28}}
          @value={{array this.width}}
          @onValueChange={{this.setWidth}}
          @getThumbLabel={{thumbLabel "Width"}}
          style="width: 8rem"
        />
      </Label>
      <Label><Checkbox @checked={{this.dark}} @onCheckedChange={{this.toggleDark}} />
        Dark values</Label>
    </div>
    <div style={{this.style}}>
      <PlaceAutocomplete
        aria-label="Search a place"
        placeholder="Type: stan"
        @search={{search}}
        @debounce={{0}}
        @onSelect={{this.noop}}
      />
      <DirectionsSteps @route={{ROUTE}} style="margin-top: 1rem; max-width: 24rem" />
    </div>
  </template>
}
