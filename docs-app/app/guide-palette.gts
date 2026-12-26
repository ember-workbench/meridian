import Component from '@glimmer/component'
import type Owner from '@ember/owner'
import { registerDestructor } from '@ember/destroyable'
import { service } from '@ember/service'
import type RouterService from '@ember/routing/router-service'
import type { Doc, Hit, SearchProvider, SearchQuery } from '@scribe-ts/core'
import { local } from '@scribe-ts/local'
import { CommandPalette, PaletteMachine } from '@scribe-ts/palette'
import { SECTIONS } from './pages.ts'

/** One search entry: a page (its h1), or one h2 or h3 section of it. */
export interface GuideEntry extends Doc {
  /** The URL of the page, with `#anchor` for a section. */
  id: string
  title: string
  page: string
  text: string
}

// Vite finds the page sources at build time. Each one loads on the first search, not with the guide.
const SOURCES = import.meta.glob<string>('./pages/*/*.gts', { query: '?raw', import: 'default' })

/** A template to plain text: no tags, no `{{…}}`, and no entities. */
const plain = (html: string) =>
  html
    .replace(/<[^>]*>/g, ' ')
    .replace(/(?<!\\)\{\{[^}]*\}\}/g, ' ')
    .replace(/\\\{\{/g, '{{')
    .replace(/&lt;/g, '<')
    .replace(/&gt;/g, '>')
    .replace(/&amp;/g, '&')
    .replace(/\s+/g, ' ')
    .replace(/ ([.,:;])/g, '$1')
    .trim()

const slug = (heading: string) =>
  heading
    .toLowerCase()
    .replace(/[^\p{L}\p{N} _-]/gu, '')
    .replace(/ /g, '-')

/**
 * The templates of a page, with no code between them. A page can have one template for each part.
 * The code samples go first, because a sample can have a template too. The last template is the
 * page: its text comes before the parts, so that it is the text of the page.
 */
function templatesOf(source: string): string {
  const code = source.replace(/^(?:export )?const \w+ = `(?:\\[\s\S]|[^`\\])*`/gm, '')
  const templates = [...code.matchAll(/^ *(?:const \w+ = )?<template>([\s\S]*?)<\/template>$/gm)]
  const parts = templates.map(match => match[1]!)
  return [...parts.splice(-1), ...parts].join('\n')
}

/** The entries of one page. `source` is the `.gts` file of the page; its h2 and h3 are sections. */
export function entriesOf(
  page: { url: string; title: string; summary: string },
  source: string,
): GuideEntry[] {
  const template = templatesOf(source)
  // [intro, level, heading, body, level, heading, body, …]
  const parts = template.split(/<h([23])>([\s\S]*?)<\/h\1>/)
  const short = (text: string) => plain(text).slice(0, 300)
  const entries: GuideEntry[] = [
    {
      id: page.url,
      title: page.title,
      page: page.title,
      text: short(`${page.summary} ${parts[0]}`),
    },
  ]
  const seen = new Map<string, number>()
  for (let i = 1; i < parts.length; i += 3) {
    const title = plain(parts[i + 1]!)
    // A page can repeat a heading: MiniSearch needs unique ids, and GitHub adds -1, -2.
    const base = slug(title)
    const count = seen.get(base) ?? 0
    seen.set(base, count + 1)
    const anchor = count ? `${base}-${count}` : base
    entries.push({
      id: `${page.url}#${anchor}`,
      title,
      page: page.title,
      text: short(parts[i + 2]!),
    })
  }
  return entries
}

async function loadGuide(): Promise<SearchProvider> {
  const pages = await Promise.all(
    SECTIONS.flatMap(section =>
      section.pages.map(async page => {
        const load = SOURCES[`./pages/${section.slug}/${page.slug}.gts`]
        const url = `/${section.slug}/${page.slug}`
        // Two sections can have a page with the same title (the map and the React ports).
        const title = `${section.title} › ${page.title}`
        return entriesOf({ url, title, summary: page.summary }, load ? await load() : '')
      }),
    ),
  )
  const schema = { searchable: ['title', 'page', 'text'] }
  return local({ engine: 'minisearch', indexes: { guide: { schema, docs: pages.flat() } } })
}

let guide: Promise<SearchProvider> | undefined

/** The guide index as a search provider. It reads the pages on its first search. */
const guideSearch: SearchProvider = {
  name: 'guide',
  supports: [],
  async search<T extends Doc = Doc>(index: string, query: SearchQuery) {
    return (await (guide ??= loadGuide())).search<T>(index, query)
  },
  async multiSearch(requests) {
    return (await (guide ??= loadGuide())).multiSearch(requests)
  },
}

const label = (hit: Hit) => {
  const { title, page } = hit.document as GuideEntry
  return title === page ? title : `${page} › ${title}`
}

/** Scrolls to the h2 or h3 with the text `title`. The headings have no ids, so the text finds them. */
function scrollWhenThere(title: string) {
  const scroll = () => {
    const heading = [...document.querySelectorAll('main h2, main h3')].find(
      h => plain(h.textContent ?? '') === title,
    )
    heading?.scrollIntoView()
    return Boolean(heading)
  }
  if (scroll()) return
  const observer = new MutationObserver(() => scroll() && observer.disconnect())
  observer.observe(document.body, { childList: true, subtree: true })
  setTimeout(() => observer.disconnect(), 10_000)
}

/** True on ember-workbench.dev: the Workbench adds its own palette to each page. */
const hasWorkbenchPalette = () =>
  document.querySelector('script[src*="command-palette/boot.js"]') !== null

/**
 * The Scribe palette over the guide: ⌘K / Ctrl+K, or a search control of the shared header and
 * footer, opens it. On ember-workbench.dev the palette of the Workbench takes its place.
 */
export default class GuidePalette extends Component {
  @service declare router: RouterService

  hasWorkbenchPalette = hasWorkbenchPalette()

  palette = new PaletteMachine({
    commands: [],
    search: {
      provider: guideSearch,
      index: 'guide',
      label,
      onSelect: hit => this.go(hit.document as GuideEntry),
    },
  })

  constructor(owner: Owner, args: object) {
    super(owner, args)
    // The shared header and footer are generated, so the click comes from the document.
    document.addEventListener('click', this.onClick)
    registerDestructor(this, () => document.removeEventListener('click', this.onClick))
  }

  onClick = (event: MouseEvent) => {
    const control =
      event.target instanceof Element && event.target.closest('[data-workbench-search]')
    if (!control || hasWorkbenchPalette()) return
    if (event.metaKey || event.ctrlKey || event.shiftKey) return
    event.preventDefault()
    this.palette.open()
  }

  async go({ id, title }: GuideEntry) {
    const [path, anchor] = id.split('#')
    await this.router.transitionTo(path!)
    if (anchor) scrollWhenThere(title)
  }

  <template>
    {{#unless this.hasWorkbenchPalette}}
      <CommandPalette @palette={{this.palette}} @placeholder="Search the guide…" />
    {{/unless}}
  </template>
}
