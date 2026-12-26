---
title: Meridian/Introduction
order: 0
---

# Meridian stories

Each Meridian component and each provider adapter has a story here. Select a story in the
sidebar, then change its controls. The Actions panel logs each callback.

- **Map**: the map, sources and layers, markers, popups, controls and clusters.
- **UI**: place search and directions.
- **Draw and deck**: drawing with Terra Draw, deck.gl layers and hexagon clusters.
- **Providers**: one story for each adapter, with the result of a real call.

## Where the data comes from

- The maps use the [OpenFreeMap](https://openfreemap.org/) Liberty style. It is free and needs
  no key.
- Place search uses the public Photon server. Routes use the Valhalla demo server.
- The Nominatim story sends a request only when you press its button. The usage policy of the
  public server does not permit a request for each key that you press.
- An adapter that needs a key shows a **recorded response**: the fixtures of its tests. Those
  stories send no request.

The [guide](https://ember-workbench.dev/meridian/guide/) shows how to install and use each package.
