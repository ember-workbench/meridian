import { defineMeridian, type CapabilityFunction } from '@meridian-ts/core'
import { nominatim } from '@meridian-ts/nominatim'
import { LatticeGrid } from '@ember-lattice/ember'
import { valhalla } from '@meridian-ts/valhalla'

// One provider for each capability. This step makes no request.
const routing = valhalla()
const meridian = defineMeridian({ geocoding: nominatim(), routing, elevation: routing })

const FUNCTIONS: CapabilityFunction[] = [
  'geocoding.forward',
  'geocoding.autocomplete',
  'routing.directions',
  'elevation.at',
  'timezone.at',
]

const providerOf = (name: CapabilityFunction) => {
  const capability = name.split('.')[0] as keyof typeof meridian.providers
  return meridian.providers[capability]?.name ?? 'none'
}
const functionName = (name: CapabilityFunction) => name
const answer = (name: CapabilityFunction) => (meridian.supports(name) ? 'true' : 'false')

<template>
  <div class="lattice-frame" style="--rows: 5">
    <LatticeGrid @data={{FUNCTIONS}} @label="Functions and providers" as |g|>
      <g.Column @id="function" @label="Function" @value={{functionName}} />
      <g.Column @id="provider" @label="Provider" @value={{providerOf}} />
      <g.Column @id="supports" @label="meridian.supports(…)" @value={{answer}} />
    </LatticeGrid>
  </div>
</template>
