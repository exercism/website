import { diffArrays, diffWordsWithSpace } from 'diff'
import type { ForumUser, PostRevision } from '@/components/forum/types'

// One edit of a post: the version it replaced and the version it produced.
export interface PostEdit {
  number: number
  editor: ForumUser | null
  editedAt: string
  before: string
  after: string
}

export interface DiffPart {
  text: string
  changed: boolean
}

export interface DiffLine {
  kind: 'same' | 'removed' | 'added'
  parts: DiffPart[]
}

// A row lines up a line of the older version with the line of the newer
// version that replaced it. A side is null when the other side added or
// removed a line with nothing opposite it.
export interface DiffRow {
  before: DiffLine | null
  after: DiffLine | null
}

// A revision holds the markdown that edit `number` replaced, and records who
// made that edit and when. The edit produced the next revision's markdown, or
// the post's current markdown for the latest edit.
export function buildPostEdits(
  revisions: PostRevision[],
  currentMarkdown: string
): PostEdit[] {
  const ordered = [...revisions].sort((a, b) => a.number - b.number)
  return ordered.map((revision, index) => ({
    number: revision.number,
    editor: revision.author,
    editedAt: revision.created_at,
    before: revision.content_markdown,
    after:
      index + 1 < ordered.length
        ? ordered[index + 1].content_markdown
        : currentMarkdown,
  }))
}

export function diffMarkdown(before: string, after: string): DiffRow[] {
  const rows: DiffRow[] = []
  let removed: string[] = []

  for (const change of diffArrays(splitLines(before), splitLines(after))) {
    if (change.removed) {
      removed = change.value
    } else if (change.added) {
      rows.push(...pairChangedLines(removed, change.value))
      removed = []
    } else {
      rows.push(...pairChangedLines(removed, []))
      removed = []
      rows.push(
        ...change.value.map((line) => ({
          before: sameLine(line),
          after: sameLine(line),
        }))
      )
    }
  }
  rows.push(...pairChangedLines(removed, []))
  return rows
}

// Removed lines followed by added lines were most likely edited, so the first
// removed line pairs with the first added line and gets a word diff.
function pairChangedLines(removed: string[], added: string[]): DiffRow[] {
  const rows: DiffRow[] = []
  for (let index = 0; index < Math.max(removed.length, added.length); index++) {
    const oldLine = removed.at(index)
    const newLine = added.at(index)
    if (oldLine !== undefined && newLine !== undefined) {
      rows.push(diffLine(oldLine, newLine))
    } else {
      rows.push({
        before: oldLine === undefined ? null : wholeLine('removed', oldLine),
        after: newLine === undefined ? null : wholeLine('added', newLine),
      })
    }
  }
  return rows
}

function diffLine(oldLine: string, newLine: string): DiffRow {
  const changes = diffWordsWithSpace(oldLine, newLine)
  return {
    before: {
      kind: 'removed',
      parts: changes
        .filter((c) => !c.added)
        .map((c) => ({ text: c.value, changed: c.removed })),
    },
    after: {
      kind: 'added',
      parts: changes
        .filter((c) => !c.removed)
        .map((c) => ({ text: c.value, changed: c.added })),
    },
  }
}

function sameLine(text: string): DiffLine {
  return { kind: 'same', parts: [{ text, changed: false }] }
}

function wholeLine(kind: 'removed' | 'added', text: string): DiffLine {
  return { kind, parts: [{ text, changed: true }] }
}

function splitLines(markdown: string): string[] {
  return markdown.replace(/\r\n/g, '\n').replace(/\n$/, '').split('\n')
}
