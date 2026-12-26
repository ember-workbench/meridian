import type { Section } from '../../pages.ts'
import Draw from './draw.gts'
import Deck from './deck.gts'
import Hexagons from './hexagons.gts'
import Wayback from './wayback.gts'

const section: Section = {
  slug: 'extras',
  title: 'Extras',
  pages: [
    {
      slug: 'draw',
      title: 'Draw and edit',
      summary: 'Draw, select and edit GeoJSON features on the map with @meridian-ts/draw.',
      component: Draw,
    },
    {
      slug: 'deck',
      title: 'deck.gl layers',
      summary: 'deck.gl layers as components on a Meridian map with @meridian-ts/deck.',
      component: Deck,
    },
    {
      slug: 'hexagons',
      title: 'Hexagon clusters',
      summary: 'Thousands of points in H3 hexagon cells, with a colour and a height for the count.',
      component: Hexagons,
    },
    {
      slug: 'wayback',
      title: 'Wayback imagery',
      summary: 'Satellite imagery of past dates, with a timeline, a swipe and a change finder.',
      component: Wayback,
    },
  ],
}

export default section
