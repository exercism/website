import { EditorView } from '@codemirror/view'
import { HighlightStyle, syntaxHighlighting } from '@codemirror/language'
import { tags } from '@lezer/highlight'

const background = '#faf7ef'
const surface = '#f3efe4'
const raised = '#e9e2cf'
const border = '#ddd6c4'
const ink = '#2a2622'
const black = '#1f1c18'
const blue = '#234a7d'
const plum = '#8a2f5e'
const teal = '#17635e'
const green = '#4a6410'
const ochre = '#7d5a00'
const sienna = '#9a4a12'
const red = '#a8322a'
const graphite = '#5c554a'
const comment = '#736b5e'

const paperEditorTheme = EditorView.theme(
  {
    '&': {
      color: ink,
      backgroundColor: background,
    },
    '.cm-content': {
      caretColor: black,
    },
    '.cm-cursor, .cm-dropCursor': {
      borderLeftColor: black,
      borderLeftWidth: '2px',
    },
    '&.cm-focused > .cm-scroller > .cm-selectionLayer .cm-selectionBackground, .cm-selectionBackground, .cm-content ::selection':
      { backgroundColor: 'rgba(35, 74, 125, 0.16)' },
    '.cm-panels': { backgroundColor: surface, color: ink },
    '.cm-panels.cm-panels-top': { borderBottom: `1px solid ${border}` },
    '.cm-panels.cm-panels-bottom': { borderTop: `1px solid ${border}` },
    '.cm-searchMatch': {
      backgroundColor: 'rgba(233, 196, 106, 0.45)',
      outline: '1px solid #b08a2e',
    },
    '.cm-searchMatch.cm-searchMatch-selected': {
      backgroundColor: 'rgba(35, 74, 125, 0.22)',
    },
    '.cm-activeLine': { backgroundColor: 'rgba(31, 28, 24, 0.04)' },
    '.cm-selectionMatch': { backgroundColor: 'rgba(35, 74, 125, 0.1)' },
    '&.cm-focused .cm-matchingBracket': {
      color: black,
      backgroundColor: raised,
      outline: '1px solid #b9b09b',
    },
    '&.cm-focused .cm-nonmatchingBracket': {
      color: red,
      backgroundColor: 'transparent',
    },
    '.cm-gutters': {
      backgroundColor: background,
      color: '#8a8172',
      borderRight: `1px solid ${border}`,
    },
    '.cm-activeLineGutter': {
      backgroundColor: surface,
      color: black,
    },
    '.cm-foldPlaceholder': {
      backgroundColor: raised,
      border: 'none',
      color: graphite,
    },
    '.cm-tooltip': {
      border: `1px solid ${border}`,
      backgroundColor: background,
    },
    '.cm-tooltip .cm-tooltip-arrow:before': {
      borderTopColor: 'transparent',
      borderBottomColor: 'transparent',
    },
    '.cm-tooltip .cm-tooltip-arrow:after': {
      borderTopColor: background,
      borderBottomColor: background,
    },
    '.cm-tooltip-autocomplete': {
      '& > ul > li[aria-selected]': {
        backgroundColor: raised,
        color: black,
      },
    },
  },
  { dark: false }
)

const paperHighlightStyle = HighlightStyle.define([
  {
    tag: [tags.keyword, tags.controlKeyword, tags.moduleKeyword],
    color: plum,
    fontWeight: '600',
  },
  {
    tag: [
      tags.function(tags.variableName),
      tags.function(tags.propertyName),
      tags.labelName,
    ],
    color: blue,
  },
  { tag: [tags.definition(tags.name), tags.macroName], color: blue },
  { tag: [tags.typeName, tags.className, tags.namespace], color: ochre },
  { tag: [tags.propertyName, tags.attributeName], color: teal },
  { tag: [tags.name, tags.character, tags.separator], color: ink },
  {
    tag: [
      tags.number,
      tags.bool,
      tags.atom,
      tags.null,
      tags.color,
      tags.constant(tags.name),
      tags.standard(tags.name),
      tags.special(tags.variableName),
      tags.self,
    ],
    color: sienna,
  },
  {
    tag: [
      tags.string,
      tags.special(tags.string),
      tags.processingInstruction,
      tags.inserted,
    ],
    color: green,
  },
  { tag: [tags.regexp, tags.escape, tags.url, tags.link], color: teal },
  {
    tag: [
      tags.operator,
      tags.operatorKeyword,
      tags.modifier,
      tags.annotation,
      tags.meta,
    ],
    color: graphite,
  },
  { tag: [tags.punctuation, tags.bracket], color: graphite },
  { tag: tags.comment, color: comment, fontStyle: 'italic' },
  { tag: [tags.deleted, tags.invalid], color: red },
  { tag: tags.changed, color: ochre },
  { tag: tags.heading, color: black, fontWeight: 'bold' },
  { tag: tags.strong, fontWeight: 'bold' },
  { tag: tags.emphasis, fontStyle: 'italic' },
  { tag: tags.strikethrough, textDecoration: 'line-through' },
  { tag: tags.link, textDecoration: 'underline' },
])

export const paper = [paperEditorTheme, syntaxHighlighting(paperHighlightStyle)]
