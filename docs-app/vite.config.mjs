import { defineConfig } from 'vite'
import { extensions, classicEmberSupport, ember } from '@embroider/vite'
import { babel } from '@rollup/plugin-babel'

export default defineConfig({
  // The guide is served from ember-workbench.dev/meridian/guide/.
  base: process.env.MERIDIAN_GUIDE ? '/meridian/guide/' : '/',
  plugins: [classicEmberSupport(), ember(), babel({ babelHelpers: 'runtime', extensions })],
})
