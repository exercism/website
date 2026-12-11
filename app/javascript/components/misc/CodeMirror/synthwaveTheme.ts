import { EditorView } from '@codemirror/view'
import { HighlightStyle, syntaxHighlighting } from '@codemirror/language'
import { tags } from '@lezer/highlight'

const background = '#1a1027'
const surface = '#291a3b'
const raised = '#382552'
const border = '#35234f'
const white = '#fdf7ff'
const text = '#dcd0f0'
const pink = '#ff7edb'
const hotPink = '#f92aad'
const cyan = '#36f9f6'
const yellow = '#fede5d'
const orange = '#ff8b39'
const coral = '#f97e72'
const mint = '#72f1b8'
const red = '#fe4450'
const comment = '#848bbd'
const punctuation = '#b6b1b1'

const synthwaveEditorTheme = EditorView.theme(
  {
    '&': {
      color: text,
      backgroundColor: background,
    },
    '.cm-content': {
      caretColor: pink,
    },
    '.cm-cursor, .cm-dropCursor': {
      borderLeftColor: pink,
      borderLeftWidth: '2px',
      boxShadow: `0 0 6px ${hotPink}`,
    },
    '&.cm-focused > .cm-scroller > .cm-selectionLayer .cm-selectionBackground, .cm-selectionBackground, .cm-content ::selection':
      { backgroundColor: 'rgba(255, 126, 219, 0.2)' },
    '.cm-panels': { backgroundColor: surface, color: text },
    '.cm-panels.cm-panels-top': { borderBottom: `1px solid ${border}` },
    '.cm-panels.cm-panels-bottom': { borderTop: `1px solid ${border}` },
    '.cm-searchMatch': {
      backgroundColor: 'rgba(54, 249, 246, 0.15)',
      outline: `1px solid ${cyan}`,
    },
    '.cm-searchMatch.cm-searchMatch-selected': {
      backgroundColor: 'rgba(54, 249, 246, 0.3)',
    },
    '.cm-activeLine': { backgroundColor: 'rgba(255, 126, 219, 0.05)' },
    '.cm-selectionMatch': { backgroundColor: 'rgba(255, 126, 219, 0.12)' },
    '&.cm-focused .cm-matchingBracket': {
      color: cyan,
      backgroundColor: 'transparent',
      outline: `1px solid ${cyan}`,
    },
    '&.cm-focused .cm-nonmatchingBracket': {
      color: red,
      backgroundColor: 'transparent',
    },
    '.cm-gutters': {
      backgroundColor: background,
      color: '#6b5a8e',
      borderRight: `1px solid ${border}`,
    },
    '.cm-activeLineGutter': {
      backgroundColor: surface,
      color: pink,
    },
    '.cm-foldPlaceholder': {
      backgroundColor: 'transparent',
      border: 'none',
      color: comment,
    },
    '.cm-tooltip': {
      border: `1px solid ${border}`,
      backgroundColor: surface,
    },
    '.cm-tooltip .cm-tooltip-arrow:before': {
      borderTopColor: 'transparent',
      borderBottomColor: 'transparent',
    },
    '.cm-tooltip .cm-tooltip-arrow:after': {
      borderTopColor: surface,
      borderBottomColor: surface,
    },
    '.cm-tooltip-autocomplete': {
      '& > ul > li[aria-selected]': {
        backgroundColor: raised,
        color: white,
      },
    },
  },
  { dark: true }
)

const synthwaveHighlightStyle = HighlightStyle.define([
  {
    tag: [
      tags.keyword,
      tags.controlKeyword,
      tags.moduleKeyword,
      tags.operator,
      tags.operatorKeyword,
      tags.modifier,
    ],
    color: yellow,
    textShadow: '0 0 2px #393a33, 0 0 8px #f39f05, 0 0 2px #f39f05',
  },
  {
    tag: [
      tags.function(tags.variableName),
      tags.function(tags.propertyName),
      tags.labelName,
      tags.macroName,
      tags.escape,
    ],
    color: cyan,
    textShadow:
      '0 0 2px #001716, 0 0 3px #03edf9, 0 0 5px #03edf9, 0 0 8px #03edf9',
  },
  {
    tag: [tags.typeName, tags.className, tags.namespace, tags.self],
    color: red,
    textShadow:
      '0 0 2px #000, 0 0 10px #fc1f2c, 0 0 5px #fc1f2c, 0 0 25px #fc1f2c',
  },
  {
    tag: [tags.name, tags.propertyName, tags.character],
    color: pink,
    textShadow:
      '0 0 2px #100c0f, 0 0 8px #f92aad, 0 0 18px rgba(249, 42, 173, 0.6)',
  },
  { tag: tags.attributeName, color: yellow },
  {
    tag: [
      tags.number,
      tags.bool,
      tags.atom,
      tags.null,
      tags.color,
      tags.regexp,
      tags.constant(tags.name),
      tags.standard(tags.name),
      tags.special(tags.variableName),
    ],
    color: coral,
  },
  {
    tag: [tags.string, tags.special(tags.string), tags.inserted],
    color: orange,
  },
  {
    tag: [tags.tagName, tags.processingInstruction, tags.annotation, tags.meta],
    color: mint,
    textShadow: '0 0 2px #100c0f, 0 0 10px #257c55',
  },
  { tag: [tags.url, tags.link], color: cyan, textDecoration: 'underline' },
  { tag: [tags.punctuation, tags.bracket, tags.separator], color: punctuation },
  { tag: tags.comment, color: comment, fontStyle: 'italic' },
  { tag: [tags.deleted, tags.invalid], color: red },
  { tag: tags.changed, color: yellow },
  { tag: tags.heading, color: pink, fontWeight: 'bold' },
  { tag: tags.strong, fontWeight: 'bold' },
  { tag: tags.emphasis, fontStyle: 'italic' },
  { tag: tags.strikethrough, textDecoration: 'line-through' },
])

export const synthwave = [
  synthwaveEditorTheme,
  syntaxHighlighting(synthwaveHighlightStyle),
]
