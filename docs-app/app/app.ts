import Application from '@ember/application'
import compatModules from '@embroider/virtual/compat-modules'
import Resolver from 'ember-resolver'
import loadInitializers from 'ember-load-initializers'
import config from 'docs-app/config/environment'
// The guide examples and the guide palette use Joinery, Lattice and Formwright styles.
import '@ember-joinery/ember/tokens.css'
import '@ember-joinery/ember/themes/zinc.css'
import '@ember-joinery/ember/joinery.css'
import '@ember-lattice/theme/lattice.css'
import '@ember-formwright/ember/theme.css'
import '@meridian-ts/ember/theme.css'
import '@meridian-ts/wayback/theme.css'
import './styles/guide.css'
import './styles/workbench-footer.css'

export default class App extends Application {
  modulePrefix = config.modulePrefix
  podModulePrefix = config.podModulePrefix
  Resolver = Resolver.withModules(compatModules)
}

loadInitializers(App, config.modulePrefix, compatModules)

// The Joinery theme reads the `dark` class. The guide follows the colour scheme of the system.
const darkScheme = window.matchMedia('(prefers-color-scheme: dark)')
const followScheme = () => document.documentElement.classList.toggle('dark', darkScheme.matches)
followScheme()
darkScheme.addEventListener('change', followScheme)
