import { HighlightStyle } from '@codemirror/language'
import { tags } from '@lezer/highlight'

/**
 * How markdown looks while it is being written: bold text is bold, a heading
 * is larger, code is in the code font. The markers (**, _, #, >) stay visible
 * but quieter, so the author still sees and edits the markdown itself. The
 * colours are the site's theme variables, so this works in every theme.
 */
export const markdownHighlight = HighlightStyle.define([
  { tag: tags.heading1, fontWeight: '700', fontSize: '1.3em' },
  { tag: tags.heading2, fontWeight: '700', fontSize: '1.18em' },
  {
    tag: [tags.heading3, tags.heading4, tags.heading5, tags.heading6],
    fontWeight: '700',
  },
  { tag: tags.strong, fontWeight: '700', color: 'var(--textColor1)' },
  { tag: tags.emphasis, fontStyle: 'italic' },
  { tag: tags.strikethrough, textDecoration: 'line-through' },
  {
    tag: tags.monospace,
    fontFamily: '"Source Code Pro", monospace',
    fontSize: '0.92em',
  },
  { tag: [tags.link, tags.url], color: 'var(--colorPurpleToBrightPurple)' },
  { tag: tags.quote, color: 'var(--textColor5)' },
  // The markers: **, _, `, #, >, the list's -, the link's brackets.
  {
    tag: [tags.processingInstruction, tags.meta, tags.contentSeparator],
    color: 'var(--textColor6)',
  },
])
