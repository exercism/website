import { EditorView } from '@codemirror/view'
import { HighlightStyle, syntaxHighlighting } from '@codemirror/language'
import { tags } from '@lezer/highlight'

const background = '#ffffff'
const surface = '#fff4f9'
const raised = '#fce4f0'
const border = '#fce4f0'
const brand = '#da1884'
const ink = '#4a0a33'
const keyword = '#b8136f'
const violet = '#7b2cbf'
const sky = '#1b66a6'
const teal = '#0a7068'
const apricot = '#a14a08'
const coral = '#b33c0b'
const plum = '#7e3a66'
const mauve = '#93507b'
const comment = '#7d5a75'
const red = '#c81e3a'

const pinkEditorTheme = EditorView.theme(
  {
    '&': {
      color: ink,
      backgroundColor: background,
    },
    '.cm-content': {
      caretColor: brand,
    },
    '.cm-cursor, .cm-dropCursor': {
      borderLeftColor: brand,
      borderLeftWidth: '2px',
    },
    '&.cm-focused > .cm-scroller > .cm-selectionLayer .cm-selectionBackground, .cm-selectionBackground, .cm-content ::selection':
      { backgroundColor: 'rgba(218, 24, 132, 0.18)' },
    '.cm-panels': { backgroundColor: surface, color: ink },
    '.cm-panels.cm-panels-top': { borderBottom: `1px solid ${border}` },
    '.cm-panels.cm-panels-bottom': { borderTop: `1px solid ${border}` },
    '.cm-searchMatch': {
      backgroundColor: 'rgba(255, 201, 60, 0.35)',
      outline: '1px solid #e0a800',
    },
    '.cm-searchMatch.cm-searchMatch-selected': {
      backgroundColor: 'rgba(218, 24, 132, 0.2)',
    },
    '.cm-activeLine': { backgroundColor: 'rgba(218, 24, 132, 0.05)' },
    '.cm-selectionMatch': { backgroundColor: 'rgba(218, 24, 132, 0.1)' },
    '&.cm-focused .cm-matchingBracket': {
      color: keyword,
      backgroundColor: raised,
      outline: '1px solid #f2a1c8',
    },
    '&.cm-focused .cm-nonmatchingBracket': {
      color: red,
      backgroundColor: 'transparent',
    },
    '.cm-gutters': {
      backgroundColor: background,
      color: '#9a6185',
      borderRight: `1px solid ${border}`,
    },
    '.cm-activeLineGutter': {
      backgroundColor: surface,
      color: keyword,
    },
    '.cm-foldPlaceholder': {
      backgroundColor: raised,
      border: 'none',
      color: plum,
    },
    '.cm-tooltip': {
      border: `1px solid ${border}`,
      backgroundColor: '#ffffff',
    },
    '.cm-tooltip .cm-tooltip-arrow:before': {
      borderTopColor: 'transparent',
      borderBottomColor: 'transparent',
    },
    '.cm-tooltip .cm-tooltip-arrow:after': {
      borderTopColor: '#ffffff',
      borderBottomColor: '#ffffff',
    },
    '.cm-tooltip-autocomplete': {
      '& > ul > li[aria-selected]': {
        backgroundColor: raised,
        color: ink,
      },
    },
  },
  { dark: false }
)

const pinkHighlightStyle = HighlightStyle.define([
  {
    tag: [tags.keyword, tags.controlKeyword, tags.moduleKeyword],
    color: keyword,
    fontWeight: '600',
  },
  {
    tag: [
      tags.function(tags.variableName),
      tags.function(tags.propertyName),
      tags.labelName,
    ],
    color: violet,
  },
  { tag: [tags.definition(tags.name), tags.macroName], color: violet },
  { tag: [tags.typeName, tags.className, tags.namespace], color: sky },
  { tag: [tags.propertyName, tags.attributeName], color: plum },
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
    color: apricot,
  },
  {
    tag: [
      tags.string,
      tags.special(tags.string),
      tags.processingInstruction,
      tags.inserted,
    ],
    color: teal,
  },
  { tag: [tags.regexp, tags.escape, tags.url, tags.link], color: coral },
  {
    tag: [
      tags.operator,
      tags.operatorKeyword,
      tags.modifier,
      tags.annotation,
      tags.meta,
    ],
    color: mauve,
  },
  { tag: [tags.punctuation, tags.bracket], color: mauve },
  { tag: tags.comment, color: comment, fontStyle: 'italic' },
  { tag: [tags.deleted, tags.invalid], color: red },
  { tag: tags.changed, color: apricot },
  { tag: tags.heading, color: keyword, fontWeight: 'bold' },
  { tag: tags.strong, fontWeight: 'bold' },
  { tag: tags.emphasis, fontStyle: 'italic' },
  { tag: tags.strikethrough, textDecoration: 'line-through' },
  { tag: tags.link, textDecoration: 'underline' },
])

export const pink = [pinkEditorTheme, syntaxHighlighting(pinkHighlightStyle)]
