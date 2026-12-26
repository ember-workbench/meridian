import { LinkTo } from '@ember/routing'
import { array } from '@ember/helper'
import { LatticeGrid } from '@ember-lattice/ember'
import {
  CAPABILITY_FUNCTIONS,
  supportsOf,
  type CapabilityFunction,
  type Provider,
} from '@meridian-ts/core'
import { aws } from '@meridian-ts/aws'
import { esri } from '@meridian-ts/esri'
import { google } from '@meridian-ts/google'
import { here } from '@meridian-ts/here'
import { mapbox } from '@meridian-ts/mapbox'
import { maptiler } from '@meridian-ts/maptiler'
import { nominatim } from '@meridian-ts/nominatim'
import { pelias } from '@meridian-ts/pelias'
import { photon } from '@meridian-ts/photon'
import { stadia } from '@meridian-ts/stadia'
import { valhalla } from '@meridian-ts/valhalla'

// The table reads the adapters themselves, so it cannot be different from the code. To make an
// adapter object does not make a request.
const ADAPTERS: { slug: string; title: string; provider: Provider }[] = [
  { slug: 'nominatim', title: 'Nominatim', provider: nominatim() },
  { slug: 'photon', title: 'Photon', provider: photon() },
  { slug: 'pelias', title: 'Pelias', provider: pelias() },
  { slug: 'valhalla', title: 'Valhalla', provider: valhalla() },
  { slug: 'stadia', title: 'Stadia Maps', provider: stadia() },
  { slug: 'maptiler', title: 'MapTiler', provider: maptiler() },
  { slug: 'mapbox', title: 'Mapbox', provider: mapbox() },
  { slug: 'google', title: 'Google', provider: google() },
  { slug: 'here', title: 'HERE', provider: here() },
  { slug: 'esri', title: 'Esri', provider: esri({ apiKey: '' }) },
  { slug: 'aws', title: 'AWS', provider: aws({ apiKey: '', region: 'us-east-1' }) },
]

const ROWS = ADAPTERS.map(adapter => ({ ...adapter, functions: supportsOf(adapter.provider) }))

// The value of a cell: does the adapter of the row have the function of the column?
const answerOf = (name: CapabilityFunction) => (row: (typeof ROWS)[number]) =>
  row.functions.includes(name) ? 'yes' : 'no'

<template>
  <p>
    Each row is an adapter, and each column is a capability function. The page makes the table from
    the adapter objects with
    <code>supportsOf(provider)</code>.
  </p>
  <div class="lattice-frame" style="--rows: 11">
    <LatticeGrid @data={{ROWS}} @label="Support table" as |g|>
      <g.Column @id="adapter" @label="Adapter" @pinned="start">
        <:cell as |c|>
          <LinkTo @route="page" @models={{array "providers" c.data.slug}}>{{c.data.title}}</LinkTo>
        </:cell>
      </g.Column>
      {{#each CAPABILITY_FUNCTIONS as |name|}}
        <g.Column @id={{name}} @label={{name}} @value={{answerOf name}} />
      {{/each}}
    </LatticeGrid>
  </div>

  <h2>Use the table in your application</h2>
  <p>
    <code>supportsOf(provider)</code>
    gives the function names of one adapter.
    <code>meridian.supports(name)</code>
    gives the answer for the provider that your configuration selects. A call of a function that the
    provider does not have gives an
    <code>UnsupportedCapabilityError</code>.
  </p>
</template>
