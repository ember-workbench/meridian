import type { Section } from '../../pages.ts'
import Install from './install.gts'
import FirstMap from './first-map.gts'
import FromReact from './from-react.gts'
import Testing from './testing.gts'
import Copy from './copy.gts'

const section: Section = {
  slug: 'start',
  title: 'Start',
  pages: [
    {
      slug: 'install',
      title: 'Install',
      summary: 'The packages, and what each one needs.',
      component: Install,
    },
    {
      slug: 'first-map',
      title: 'Your first map',
      summary: 'A map, a marker and a control, and how the template is the state of the map.',
      component: FirstMap,
    },
    {
      slug: 'from-react',
      title: 'Coming from React',
      summary: 'Each part of @vis.gl/react-maplibre and its Meridian equivalent.',
      component: FromReact,
    },
    {
      slug: 'testing',
      title: 'Testing',
      summary: 'Test harnesses for markers, popups, controls, place search and route steps.',
      component: Testing,
    },
    {
      slug: 'copy',
      title: 'Copy the source',
      summary: 'Copy a component or an adapter into your app, and change it.',
      component: Copy,
    },
  ],
}

export default section
