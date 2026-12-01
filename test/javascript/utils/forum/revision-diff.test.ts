import type { PostRevision } from '@/components/forum/types'
import { buildPostEdits, diffMarkdown } from '@/utils/forum/revision-diff'

function revision(
  number: number,
  content: string,
  handle: string
): PostRevision {
  return {
    number,
    content_markdown: content,
    author: { handle } as PostRevision['author'],
    created_at: `2026-11-0${number}T10:00:00Z`,
  }
}

describe('buildPostEdits', () => {
  it('pairs each version with the one that replaced it, ending at the current markdown', () => {
    const edits = buildPostEdits(
      [revision(2, 'v2', 'bob'), revision(1, 'v1', 'amy')],
      'v3'
    )

    expect(
      edits.map((edit) => [
        edit.number,
        edit.before,
        edit.after,
        edit.editor?.handle,
      ])
    ).toEqual([
      [1, 'v1', 'v2', 'amy'],
      [2, 'v2', 'v3', 'bob'],
    ])
  })
})

describe('diffMarkdown', () => {
  it('lines up an edited line with its replacement and diffs the words', () => {
    const rows = diffMarkdown('a\nold text\nz', 'a\nnew text\nz')

    expect(rows).toHaveLength(3)
    expect(rows[1].before?.parts).toEqual([
      { text: 'old', changed: true },
      { text: ' text', changed: false },
    ])
    expect(rows[1].after?.parts).toEqual([
      { text: 'new', changed: true },
      { text: ' text', changed: false },
    ])
  })

  it('leaves a gap opposite a removed line', () => {
    const rows = diffMarkdown('a\ngone\nb\n', 'a\nb')

    expect(
      rows.map((row) => [row.before?.kind ?? null, row.after?.kind ?? null])
    ).toEqual([
      ['same', 'same'],
      ['removed', null],
      ['same', 'same'],
    ])
  })
})
