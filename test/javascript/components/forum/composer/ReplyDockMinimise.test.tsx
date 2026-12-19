import React from 'react'
import { act, fireEvent, render, screen } from '@testing-library/react'
import { undo } from '@codemirror/commands'
import { EditorView } from '@codemirror/view'
import { ReplyDock } from '@/components/forum/composer/ReplyDock'
import { openReplyDock, useReplyDock } from '@/hooks/forum/use-reply-dock'

jest.mock('@inertiajs/react', () => ({
  router: { reload: jest.fn(), visit: jest.fn(), on: () => () => undefined },
}))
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

const thread = { id: 7, slug: 'a-thread', title: 'A thread' }
const toBob = { thread, replyTo: { id: 4, number: 4, handle: 'bob' } }
const edit = { id: 4, number: 4, initialMarkdown: 'Hello' }

const editor = () =>
  EditorView.findFromDOM(
    screen.getByLabelText('Post content (markdown)')
  ) as EditorView
const text = () => editor().state.doc.toString()
const minimise = () =>
  fireEvent.click(screen.getByRole('button', { name: 'Minimise' }))
const bar = (name: string) => screen.getByRole('button', { name })

function type(insert: string) {
  act(() =>
    editor().dispatch({
      changes: { from: editor().state.doc.length, insert },
      selection: { anchor: 2 },
    })
  )
}

afterEach(() => act(() => useReplyDock.getState().close()))

it('keeps the text, the cursor and the undo history', () => {
  render(<ReplyDock />)
  act(() => {
    openReplyDock(toBob)
    useReplyDock.setState({ draft: null })
  })
  type('Half written')

  minimise()
  expect(bar('Reply to bob')).toHaveFocus()

  fireEvent.click(bar('Reply to bob'))
  expect(screen.queryByRole('button', { name: 'Reply to bob' })).toBeNull()
  expect(text()).toBe('Half written')
  expect(editor().hasFocus).toBe(true)
  expect(editor().state.selection.main.head).toBe(2)

  act(() => void undo(editor()))
  expect(text()).toBe('')
})

it('comes back with a quote added to the reply', () => {
  render(<ReplyDock />)
  act(() => {
    openReplyDock(toBob)
    useReplyDock.setState({ draft: { contentMarkdown: 'Half written' } })
  })
  minimise()

  act(() => openReplyDock(toBob, { markdown: '> one\n\n' }))

  expect(screen.queryByRole('button', { name: 'Reply to bob' })).toBeNull()
  expect(text()).toBe('Half written\n\n> one\n\n')
  expect(editor().hasFocus).toBe(true)
})

it('keeps unsaved changes to a post', () => {
  render(<ReplyDock />)
  act(() => openReplyDock({ thread, edit }))
  type(' there')

  minimise()
  expect(useReplyDock.getState().hasUnsavedEdit).toBe(true)
  fireEvent.click(bar('Edit post #4'))

  expect(text()).toBe('Hello there')
  expect(useReplyDock.getState().hasUnsavedEdit).toBe(true)
})
