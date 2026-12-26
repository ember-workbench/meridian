import { createHighlighterCore, type HighlighterCore, type ShikiTransformer } from 'shiki/core'
import { createOnigurumaEngine } from 'shiki/engine/oniguruma'

/**
 * The languages of the code blocks. A page loads the grammar of a language only when one of
 * its blocks uses that language.
 */
const LANGS = {
  'glimmer-ts': () => import('shiki/langs/glimmer-ts.mjs'),
  typescript: () => import('shiki/langs/typescript.mjs'),
  handlebars: () => import('shiki/langs/handlebars.mjs'),
  bash: () => import('shiki/langs/bash.mjs'),
  css: () => import('shiki/langs/css.mjs'),
  json: () => import('shiki/langs/json.mjs'),
  jsx: () => import('shiki/langs/jsx.mjs'),
  xml: () => import('shiki/langs/xml.mjs'),
  yaml: () => import('shiki/langs/yaml.mjs'),
}

export type Lang = keyof typeof LANGS

/**
 * The guide is dark, so one dark theme. Each token colour has a contrast of 4.5:1 or more on
 * `#232427`, the background of a code block (WCAG AA).
 */
const THEME = 'github-dark-default'

let instance: Promise<HighlighterCore> | undefined
const loading = new Map<Lang, Promise<void>>()

/** One Shiki instance for all the code blocks of the guide. */
export function highlighter(): Promise<HighlighterCore> {
  return (instance ??= createHighlighterCore({
    themes: [import('shiki/themes/github-dark-default.mjs')],
    langs: [],
    engine: createOnigurumaEngine(() => import('shiki/wasm')),
  }))
}

function load(shiki: HighlighterCore, lang: Lang): Promise<void> {
  let loaded = loading.get(lang)
  if (!loaded) {
    loaded = LANGS[lang]().then(grammar => shiki.loadLanguage(grammar))
    loading.set(lang, loaded)
  }
  return loaded
}

// A code block keeps its own `<pre>` and `<code>`, so Shiki gives only the lines. The colours
// of the background and of the plain text come from the guide styles.
const linesOnly: ShikiTransformer = {
  root(root) {
    const pre = root.children[0]
    const code = pre?.type === 'element' ? pre.children[0] : undefined
    if (code?.type === 'element') root.children = code.children
  },
}

/**
 * The HTML of the lines of `code` with colours: one `span.line` for each line, with a `span`
 * for each token. Put it in a `<code>` element.
 */
export async function highlight(code: string, lang: Lang = 'typescript'): Promise<string> {
  const shiki = await highlighter()
  await load(shiki, lang)
  return shiki.codeToHtml(code.trimEnd(), {
    lang,
    theme: THEME,
    transformers: [linesOnly],
  })
}
