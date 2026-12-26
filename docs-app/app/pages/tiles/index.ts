import type { Section } from '../../pages.ts'
import OpenFreeMap from './openfreemap.gts'
import Pmtiles from './pmtiles.gts'
import MapTiler from './maptiler.gts'
import Stadia from './stadia.gts'
import Martin from './martin.gts'
import TileServerGl from './tileserver-gl.gts'
import PgTileserv from './pg-tileserv.gts'
import Raster from './raster.gts'
import Wms from './wms.gts'
import Wmts from './wmts.gts'
import StyleSwitch from './style-switch.gts'

const section: Section = {
  slug: 'tiles',
  title: 'Tile servers',
  pages: [
    {
      slug: 'openfreemap',
      title: 'OpenFreeMap',
      summary: 'The free default: four styles, no key, and the attribution that you must show.',
      component: OpenFreeMap,
    },
    {
      slug: 'pmtiles',
      title: 'PMTiles',
      summary: 'A full tileset in one static file, with no tile server.',
      component: Pmtiles,
    },
    {
      slug: 'maptiler',
      title: 'MapTiler',
      summary: 'Hosted styles from MapTiler, with your API key.',
      component: MapTiler,
    },
    {
      slug: 'stadia',
      title: 'Stadia Maps',
      summary: 'Hosted styles from Stadia Maps, with domain authentication or an API key.',
      component: Stadia,
    },
    {
      slug: 'martin',
      title: 'Martin',
      summary: 'Vector tiles from PostGIS, MBTiles and PMTiles with the Martin server.',
      component: Martin,
    },
    {
      slug: 'tileserver-gl',
      title: 'TileServer GL',
      summary: 'Styles, vector tiles and rendered raster tiles from TileServer GL.',
      component: TileServerGl,
    },
    {
      slug: 'pg-tileserv',
      title: 'pg_tileserv',
      summary: 'Vector tiles from PostGIS tables and functions with pg_tileserv.',
      component: PgTileserv,
    },
    {
      slug: 'raster',
      title: 'Raster tiles',
      summary: 'XYZ raster tiles as a source, with the OpenStreetMap tile server as the example.',
      component: Raster,
    },
    {
      slug: 'wms',
      title: 'WMS',
      summary: 'A WMS layer as a raster source that requests one image for each tile.',
      component: Wms,
    },
    {
      slug: 'wmts',
      title: 'WMTS',
      summary: 'A WMTS layer as a raster source, from the REST template of the server.',
      component: Wmts,
    },
    {
      slug: 'style-switch',
      title: 'Change the style',
      summary: 'Change the style of the map while the layers of the template stay.',
      component: StyleSwitch,
    },
  ],
}

export default section
