import type { ComponentLike } from '@glint/template'
import type { Page, Section } from '../../pages.ts'
import { portPage } from './port.gts'
import Clusters from './examples/clusters.gts'
import clustersSource from './examples/clusters.gts?raw'
import Controls from './examples/controls.gts'
import controlsSource from './examples/controls.gts?raw'
import CustomCursor from './examples/custom-cursor.gts'
import customCursorSource from './examples/custom-cursor.gts?raw'
import CustomOverlay from './examples/custom-overlay.gts'
import customOverlaySource from './examples/custom-overlay.gts?raw'
import DeckglOverlay from './examples/deckgl-overlay.gts'
import deckglOverlaySource from './examples/deckgl-overlay.gts?raw'
import DraggableMarkers from './examples/draggable-markers.gts'
import draggableMarkersSource from './examples/draggable-markers.gts?raw'
import DrawPolygon from './examples/draw-polygon.gts'
import drawPolygonSource from './examples/draw-polygon.gts?raw'
import Filter from './examples/filter.gts'
import filterSource from './examples/filter.gts?raw'
import Geocoder from './examples/geocoder.gts'
import geocoderSource from './examples/geocoder.gts?raw'
import Geojson from './examples/geojson.gts'
import geojsonSource from './examples/geojson.gts?raw'
import GeojsonAnimation from './examples/geojson-animation.gts'
import geojsonAnimationSource from './examples/geojson-animation.gts?raw'
import GetStartedBasic from './examples/get-started-basic.gts'
import getStartedBasicSource from './examples/get-started-basic.gts?raw'
import GetStartedControlled from './examples/get-started-controlled.gts'
import getStartedControlledSource from './examples/get-started-controlled.gts?raw'
import GetStartedHook from './examples/get-started-hook.gts'
import getStartedHookSource from './examples/get-started-hook.gts?raw'
import GetStartedRedux from './examples/get-started-redux.gts'
import getStartedReduxSource from './examples/get-started-redux.gts?raw'
import Globe from './examples/globe.gts'
import globeSource from './examples/globe.gts?raw'
import Heatmap from './examples/heatmap.gts'
import heatmapSource from './examples/heatmap.gts?raw'
import Interaction from './examples/interaction.gts'
import interactionSource from './examples/interaction.gts?raw'
import Layers from './examples/layers.gts'
import layersSource from './examples/layers.gts?raw'
import SideBySide from './examples/side-by-side.gts'
import sideBySideSource from './examples/side-by-side.gts?raw'
import Terrain from './examples/terrain.gts'
import terrainSource from './examples/terrain.gts?raw'
import ViewportAnimation from './examples/viewport-animation.gts'
import viewportAnimationSource from './examples/viewport-animation.gts?raw'
import ZoomToBounds from './examples/zoom-to-bounds.gts'
import zoomToBoundsSource from './examples/zoom-to-bounds.gts?raw'

interface PortPage {
  /** The folder of the example in the React repository. It is also the slug of the page. */
  folder: string
  title: string
  summary: string
  component: ComponentLike
  source: string
  notes?: string[]
}

/** A page with one example. */
function port({ folder, title, summary, component, source, notes }: PortPage): Page {
  return {
    slug: folder,
    title,
    summary,
    component: portPage({ folder, examples: [{ title, component, source }], notes }),
  }
}

const section: Section = {
  slug: 'examples',
  title: 'React example ports',
  pages: [
    {
      slug: 'get-started',
      title: 'Get started',
      summary:
        'The start examples: a map with a marker, a controlled map, and the map instance in a different component.',
      component: portPage({
        folder: 'get-started',
        examples: [
          { title: 'basic', component: GetStartedBasic, source: getStartedBasicSource },
          {
            title: 'controlled',
            component: GetStartedControlled,
            source: getStartedControlledSource,
          },
          { title: 'hook', component: GetStartedHook, source: getStartedHookSource },
          { title: 'redux', component: GetStartedRedux, source: getStartedReduxSource },
        ],
        notes: [
          'hook: Meridian has no MapProvider and no useMap. The parent component keeps the map instance from @onLoad, and passes it to the component that needs it.',
          'redux: the store is an object with tracked state. Ember needs no library for it.',
          'redux: the text that the user types stays in the input until the user selects GO. The React example replaces it when the map moves.',
          'nextjs: this example has no port. It is the basic example in a Next.js page, and Ember has no equivalent of that framework setup.',
          'The CSS of the guide sets the size of each map. The React examples set it with a style property.',
        ],
      }),
    },
    port({
      folder: 'clusters',
      title: 'Clusters',
      summary: 'A GeoJSON source with clusters, three layers, and a click that opens a cluster.',
      component: Clusters,
      source: clustersSource,
      notes: [
        'The click handler is on the cluster layer. The React example uses interactiveLayerIds on the map.',
        'The handler gets the map instance from the block of the map. The React example uses a ref.',
      ],
    }),
    port({
      folder: 'controls',
      title: 'Controls',
      summary:
        'Markers, a popup and four map controls for the largest cities of the United States.',
      component: Controls,
      source: controlsSource,
      notes: [
        'The popup shows the population and not a picture. The picture URLs in the data of the React example do not work now.',
      ],
    }),
    port({
      folder: 'custom-cursor',
      title: 'Custom cursor',
      summary: 'The cursor changes when the pointer is on a layer that the user can click.',
      component: CustomCursor,
      source: customCursorSource,
      notes: [
        'Meridian has no interactiveLayerIds. The layers of this example are in the style, so the port asks the map instance for the feature below the pointer, with queryRenderedFeatures.',
        'The style comes from its URL in the React repository. The React example imports the file.',
        'The port shows the clicked layer in the panel. The React example shows an alert.',
      ],
    }),
    port({
      folder: 'custom-overlay',
      title: 'Custom overlay',
      summary: 'An SVG overlay of pie charts that follows the camera of the map.',
      component: CustomOverlay,
      source: customOverlaySource,
      notes: [
        'The overlay renders into the canvas container of the map instance, with in-element. The React example makes a control for it.',
        'The port calculates the pie shapes with its own function. The React example uses d3-shape, which the guide does not have.',
        'The port loads the data from its URL in the React repository. The React example imports the file.',
      ],
    }),
    port({
      folder: 'deckgl-overlay',
      title: 'deck.gl overlay',
      summary: 'A deck.gl ArcLayer above the map.',
      component: DeckglOverlay,
      source: deckglOverlaySource,
      notes: [
        'The port uses the Deck component of @meridian-ts/deck. The React example makes the overlay control with useControl.',
      ],
    }),
    port({
      folder: 'draggable-markers',
      title: 'Draggable markers',
      summary: 'A marker that the user can move, and the coordinates of each drag event.',
      component: DraggableMarkers,
      source: draggableMarkersSource,
    }),
    port({
      folder: 'draw-polygon',
      title: 'Draw polygon',
      summary: 'The user draws polygons, and the page shows their area.',
      component: DrawPolygon,
      source: drawPolygonSource,
      notes: [
        'The port uses the Draw component of @meridian-ts/draw, which uses terra-draw. The React example uses mapbox-gl-draw, which the guide does not have.',
        'The buttons are a custom control. terra-draw has no control of its own.',
        'The port calculates the area with its own function. The React example uses @turf/area.',
      ],
    }),
    port({
      folder: 'filter',
      title: 'Filter',
      summary: 'The pointer on a county highlights each county with the same name.',
      component: Filter,
      source: filterSource,
      notes: [
        'The pointer handlers are on the county layer. The React example uses interactiveLayerIds and a handler on the map.',
      ],
    }),
    port({
      folder: 'geocoder',
      title: 'Geocoder',
      summary: 'A place search box in the map.',
      component: Geocoder,
      source: geocoderSource,
      notes: [
        'The port uses the GeocoderControl of Meridian. The React example uses the maplibre-gl-geocoder plugin, which the guide does not have.',
        'The port searches with Photon. The control of Meridian sends a request while the user types, and the public Nominatim server of the React example does not permit that.',
      ],
    }),
    port({
      folder: 'geojson',
      title: 'GeoJSON',
      summary: 'A fill layer of household income by state, a tooltip, and a slider for the year.',
      component: Geojson,
      source: geojsonSource,
      notes: [
        'The pointer handlers are on the layer. The React example uses interactiveLayerIds and a handler on the map.',
        'The port calculates the groups with its own function. The React example uses d3-scale and d3-array.',
        'The fill color is a step expression. The React example uses the older function syntax of the style specification.',
      ],
    }),
    port({
      folder: 'geojson-animation',
      title: 'GeoJSON animation',
      summary: 'A point that moves on a circle: the data of the source changes in each frame.',
      component: GeojsonAnimation,
      source: geojsonAnimationSource,
    }),
    port({
      folder: 'globe',
      title: 'Globe',
      summary: 'A map with the globe projection.',
      component: Globe,
      source: globeSource,
    }),
    port({
      folder: 'heatmap',
      title: 'Heatmap',
      summary: 'A heatmap layer of earthquakes, with a filter by day.',
      component: Heatmap,
      source: heatmapSource,
    }),
    port({
      folder: 'interaction',
      title: 'Interaction',
      summary: 'Each interaction handler and each camera limit of the map, as a setting.',
      component: Interaction,
      source: interactionSource,
    }),
    port({
      folder: 'layers',
      title: 'Layers',
      summary: 'The user shows, hides and colors groups of layers of the style.',
      component: Layers,
      source: layersSource,
      notes: [
        'Meridian has no styleDiffing: a change of @mapStyle replaces the full style. So the port changes the layers of the style through the map instance, with setLayoutProperty and setPaintProperty.',
        'The style comes from its URL in the React repository. The React example imports the file, and uses the immutable library.',
      ],
    }),
    port({
      folder: 'side-by-side',
      title: 'Side by side',
      summary: 'Two maps that share one view state.',
      component: SideBySide,
      source: sideBySideSource,
      notes: [
        'A change of only the padding in @viewState does not move the camera. So the port also sets the padding on the two map instances when the mode changes.',
        'The padding is the width of one map. The React example uses half of the window width, because its maps fill the window.',
      ],
    }),
    port({
      folder: 'terrain',
      title: 'Terrain',
      summary: '3D terrain, a hillshade layer, the sky and the terrain control.',
      component: Terrain,
      source: terrainSource,
    }),
    port({
      folder: 'viewport-animation',
      title: 'Viewport animation',
      summary: 'The camera flies to the city that the user selects.',
      component: ViewportAnimation,
      source: viewportAnimationSource,
      notes: ['The component keeps the map instance from @onLoad. The React example uses a ref.'],
    }),
    port({
      folder: 'zoom-to-bounds',
      title: 'Zoom to bounds',
      summary: 'A click on a neighborhood moves the camera to the bounds of that neighborhood.',
      component: ZoomToBounds,
      source: zoomToBoundsSource,
      notes: [
        'The source and its layers are components. The React example adds them to the style object.',
        'The click handler is on the fill layer. The React example uses interactiveLayerIds on the map.',
        'The port calculates the bounds with its own function. The React example uses @turf/bbox.',
      ],
    }),
  ],
}

export default section
