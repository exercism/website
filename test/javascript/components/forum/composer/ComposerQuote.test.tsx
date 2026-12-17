import React from 'react'
import { act, render, screen } from '@testing-library/react'
import { undo } from '@codemirror/commands'
import { EditorView } from '@codemirror/view'
import { Composer } from '@/components/forum/composer/Composer'
import type { DockQuote } from '@/hooks/forum/use-reply-dock'
import { requestEditorFocus } from '@/utils/forum/editor-focus'

jest.mock('@inertiajs/react', () => ({ router: { visit: jest.fn() } }))
// The editor itself, without the lazy loading around it.
jest.mock('@/components/forum/composer/MarkdownEditor', () => ({
  MarkdownEditor: jest.requireActual(
    '@/components/forum/composer/CodeMirrorEditor'
  ).default,
}))
jest.mock('@/components/forum/composer/MarkdownPreview', () => ({
  MarkdownPreview: () => null,
}))
jest.mock('@/hooks/forum/use-draft', () => ({
  useDraft: () => ({ status: 'idle', update: jest.fn() }),
}))
jest.mock('@/hooks/forum/thread-page-updates', () => ({
  useThreadPageUpdates: () => ({ postAdded: jest.fn() }),
}))
jest.mock('@/hooks/forum/use-forum-tracks', () => ({
  useForumTracks: () => [],
}))

const FIRST: DockQuote = { id: 1, markdown: '@alice wrote:\n> First\n\n' }
const SECOND: DockQuote = { id: 2, markdown: '@alice wrote:\n> Second\n\n' }

function reply(quote: DockQuote | null) {
  return (
    <Composer
      target={{
        kind: 'reply',
        thread: { id: 7, slug: 'a-thread', title: 'A thread' },
      }}
      draft={{ contentMarkdown: 'One\n\nTwo' }}
      quote={quote}
      variant="docked"
      onClose={jest.fn()}
    />
  )
}

function openReply(initialQuote: DockQuote | null = null) {
  const { rerender } = render(reply(initialQuote))
  const content = screen.getByLabelText('Post content (markdown)')
  const view = EditorView.findFromDOM(content) as EditorView
  return { view, addQuote: (quote: DockQuote) => rerender(reply(quote)) }
}

const text = (view: EditorView) => view.state.doc.toString()

describe('quoting a post', () => {
  const thread = { id: 7, slug: 'a-thread', title: 'A thread' }
  const toAlice = { id: 5, number: 5, handle: 'alice' }
  const composer = (
    replyTo?: typeof toAlice,
    quote: DockQuote | null = null
  ) => (
    <Composer
      target={{ kind: 'reply', thread, replyTo }}
      draft={null}
      quote={quote}
      variant="docked"
      onClose={jest.fn()}
    />
  )
  const editorText = () =>
    text(
      EditorView.findFromDOM(
        screen.getByLabelText('Post content (markdown)')
      ) as EditorView
    )

  it('starts the reply to that post with only the quote', () => {
    render(composer(toAlice, FIRST))

    expect(editorText()).toBe(FIRST.markdown)
  })

  it('adds no @mention when an empty reply moves to the quoted post', () => {
    const { rerender } = render(composer())

    rerender(composer(toAlice, FIRST))

    expect(editorText()).toBe(FIRST.markdown)
  })
})

describe('quoting into an open reply', () => {
  it('puts the quote where the cursor was, after the editor loses focus', () => {
    const { view, addQuote } = openReply()
    act(() => {
      view.dispatch({ selection: { anchor: 3 } })
      view.contentDOM.blur()
    })

    addQuote(FIRST)

    expect(text(view)).toBe(`One\n\n${FIRST.markdown}\n\nTwo`)
  })

  it('puts the focus back in the editor, with the cursor after the quote', () => {
    const { view, addQuote } = openReply()
    act(() => {
      view.dispatch({ selection: { anchor: 3 } })
      view.contentDOM.blur()
    })
    expect(view.contentDOM).not.toHaveFocus()

    addQuote(FIRST)

    expect(view.contentDOM).toHaveFocus()
    expect(view.state.selection.main.head).toBe(
      `One\n\n${FIRST.markdown}`.length
    )
  })

  it('puts a second quote after the first', () => {
    const { view, addQuote } = openReply()
    act(() => view.dispatch({ selection: { anchor: 3 } }))

    addQuote(FIRST)
    addQuote(SECOND)

    expect(text(view)).toBe(`One\n\n${FIRST.markdown}${SECOND.markdown}\n\nTwo`)
  })

  it('keeps text that is selected in the editor', () => {
    const { view, addQuote } = openReply()
    act(() => view.dispatch({ selection: { anchor: 3, head: 0 } }))

    addQuote(FIRST)

    expect(text(view)).toBe(`One\n\n${FIRST.markdown}\n\nTwo`)
  })

  it('is undone in one step', () => {
    const { view, addQuote } = openReply()
    act(() => view.dispatch({ selection: { anchor: 3 } }))
    addQuote(FIRST)

    act(() => void undo(view))

    expect(text(view)).toBe('One\n\nTwo')
  })

  it('takes the focus when the quote opens the reply', () => {
    const { view } = openReply(FIRST)

    expect(text(view)).toBe(`One\n\nTwo\n\n${FIRST.markdown}`)
    expect(view.contentDOM).toHaveFocus()
    expect(view.state.selection.main.head).toBe(view.state.doc.length)
  })
})

describe('asking the editor for the focus', () => {
  it('keeps the cursor where it was', () => {
    const { view } = openReply()
    act(() => {
      view.dispatch({ selection: { anchor: 3 } })
      view.contentDOM.blur()
    })

    act(() => requestEditorFocus(document.body))

    expect(view.hasFocus).toBe(true)
    expect(view.state.selection.main.head).toBe(3)
  })
})
