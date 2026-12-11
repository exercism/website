import { EditorView } from '@codemirror/view'
import { HighlightStyle, syntaxHighlighting } from '@codemirror/language'
import { tags } from '@lezer/highlight'

const background = '#0b0804'
const surface = '#181008'
const raised = '#2a1c0c'
const border = '#2e200e'
const phosphor = '#ffb000'
const white = '#fff1d6'
const text = '#e3c592'
const soft = '#ffcf70'
const yellow = '#e8de7a'
const orange = '#ff9a4d'
const sand = '#dbb477'
const bronze = '#c79a55'
const comment = '#9a7b4c'
const ember = '#ff5545'
const coral = '#ff8f73'

const amberEditorTheme = EditorView.theme(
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
      { backgroundColor: 'rgba(255, 176, 0, 0.2)' },
    '.cm-panels': { backgroundColor: surface, color: text },
    '.cm-panels.cm-panels-top': { borderBottom: `1px solid ${border}` },
    '.cm-panels.cm-panels-bottom': { borderTop: `1px solid ${border}` },
    '.cm-searchMatch': {
      backgroundColor: 'rgba(255, 176, 0, 0.15)',
      outline: `1px solid ${bronze}`,
    },
    '.cm-searchMatch.cm-searchMatch-selected': {
      backgroundColor: 'rgba(255, 176, 0, 0.3)',
    },
    '.cm-activeLine': { backgroundColor: 'rgba(255, 176, 0, 0.05)' },
    '.cm-selectionMatch': { backgroundColor: 'rgba(255, 176, 0, 0.1)' },
    '&.cm-focused .cm-matchingBracket': {
      color: phosphor,
      backgroundColor: 'transparent',
      outline: `1px solid ${bronze}`,
    },
    '&.cm-focused .cm-nonmatchingBracket': {
      color: ember,
      backgroundColor: 'transparent',
    },
    '.cm-gutters': {
      backgroundColor: background,
      color: '#6e5430',
      borderRight: `1px solid ${border}`,
    },
    '.cm-activeLineGutter': {
      backgroundColor: surface,
      color: soft,
    },
    '.cm-foldPlaceholder': {
      backgroundColor: 'transparent',
      border: 'none',
      color: bronze,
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

const amberHighlightStyle = HighlightStyle.define([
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
  { tag: [tags.propertyName, tags.attributeName], color: sand },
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
    color: orange,
  },
  {
    tag: [
      tags.string,
      tags.special(tags.string),
      tags.processingInstruction,
      tags.inserted,
    ],
    color: yellow,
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
    color: bronze,
  },
  { tag: [tags.punctuation, tags.bracket], color: '#b3915c' },
  { tag: tags.comment, color: comment, fontStyle: 'italic' },
  { tag: [tags.deleted, tags.invalid], color: ember },
  { tag: tags.changed, color: '#ffe27a' },
  { tag: tags.heading, color: white, fontWeight: 'bold' },
  { tag: tags.strong, fontWeight: 'bold' },
  { tag: tags.emphasis, fontStyle: 'italic' },
  { tag: tags.strikethrough, textDecoration: 'line-through' },
  { tag: tags.link, textDecoration: 'underline' },
])

export const amber = [amberEditorTheme, syntaxHighlighting(amberHighlightStyle)]
