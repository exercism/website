import { EditorView } from '@codemirror/view'
import { HighlightStyle, syntaxHighlighting } from '@codemirror/language'
import { tags } from '@lezer/highlight'

const background = '#060a07'
const surface = '#0d1610'
const raised = '#16251b'
const border = '#1a2b1f'
const phosphor = '#00ff41'
const white = '#e6ffec'
const text = '#b4e3c0'
const soft = '#7dffa0'
const lime = '#d4ff8f'
const teal = '#5cf2d6'
const sage = '#8fd9a8'
const moss = '#6fbf86'
const comment = '#5b8a68'
const redPill = '#ff4d5e'
const bluePill = '#4aa8ff'

const matrixEditorTheme = EditorView.theme(
  {
    '&': {
      color: text,
      backgroundColor: background,
    },
    '.cm-content': {
      caretColor: phosphor,
    },
    '.cm-cursor, .cm-dropCursor': {
      borderLeftColor: phosphor,
      borderLeftWidth: '2px',
      boxShadow: `0 0 6px ${phosphor}`,
    },
    '&.cm-focused > .cm-scroller > .cm-selectionLayer .cm-selectionBackground, .cm-selectionBackground, .cm-content ::selection':
      { backgroundColor: 'rgba(0, 255, 65, 0.18)' },
    '.cm-panels': { backgroundColor: surface, color: text },
    '.cm-panels.cm-panels-top': { borderBottom: `1px solid ${border}` },
    '.cm-panels.cm-panels-bottom': { borderTop: `1px solid ${border}` },
    '.cm-searchMatch': {
      backgroundColor: 'rgba(0, 255, 65, 0.15)',
      outline: `1px solid ${moss}`,
    },
    '.cm-searchMatch.cm-searchMatch-selected': {
      backgroundColor: 'rgba(0, 255, 65, 0.3)',
    },
    '.cm-activeLine': { backgroundColor: 'rgba(0, 255, 65, 0.04)' },
    '.cm-selectionMatch': { backgroundColor: 'rgba(0, 255, 65, 0.1)' },
    '&.cm-focused .cm-matchingBracket': {
      color: phosphor,
      backgroundColor: 'transparent',
      outline: `1px solid ${moss}`,
    },
    '&.cm-focused .cm-nonmatchingBracket': {
      color: redPill,
      backgroundColor: 'transparent',
    },
    '.cm-gutters': {
      backgroundColor: background,
      color: '#3f6b4c',
      borderRight: `1px solid ${border}`,
    },
    '.cm-activeLineGutter': {
      backgroundColor: surface,
      color: soft,
    },
    '.cm-foldPlaceholder': {
      backgroundColor: 'transparent',
      border: 'none',
      color: moss,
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

const matrixHighlightStyle = HighlightStyle.define([
  {
    tag: [tags.keyword, tags.controlKeyword, tags.moduleKeyword],
    color: phosphor,
  },
  {
    tag: [
      tags.function(tags.variableName),
      tags.function(tags.propertyName),
      tags.labelName,
    ],
    color: white,
  },
  { tag: [tags.definition(tags.name), tags.macroName], color: white },
  { tag: [tags.typeName, tags.className, tags.namespace], color: soft },
  { tag: [tags.propertyName, tags.attributeName], color: sage },
  { tag: [tags.name, tags.character, tags.separator], color: text },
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
    color: teal,
  },
  {
    tag: [
      tags.string,
      tags.special(tags.string),
      tags.processingInstruction,
      tags.inserted,
    ],
    color: lime,
  },
  { tag: [tags.regexp, tags.escape, tags.url, tags.link], color: bluePill },
  {
    tag: [
      tags.operator,
      tags.operatorKeyword,
      tags.modifier,
      tags.annotation,
      tags.meta,
    ],
    color: moss,
  },
  { tag: [tags.punctuation, tags.bracket], color: '#7aa886' },
  { tag: tags.comment, color: comment, fontStyle: 'italic' },
  { tag: [tags.deleted, tags.invalid], color: redPill },
  { tag: tags.changed, color: '#ffc34d' },
  { tag: tags.heading, color: white, fontWeight: 'bold' },
  { tag: tags.strong, fontWeight: 'bold' },
  { tag: tags.emphasis, fontStyle: 'italic' },
  { tag: tags.strikethrough, textDecoration: 'line-through' },
  { tag: tags.link, textDecoration: 'underline' },
])

export const matrix = [
  matrixEditorTheme,
  syntaxHighlighting(matrixHighlightStyle),
]
