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
const bar = (title: string) =>
  screen.getByRole('button', { name: `${title} Maximise` })
const isMinimised = () =>
  screen.queryByRole('button', { name: /Maximise/ }) !== null

function type(insert: string) {
  act(() =>
    editor().dispatch({
      changes: { from: editor().state.doc.length, insert },
      selection: { anchor: 2 },
    })
  )
}

afterEach(() => act(() => useReplyDock.getState().close()))

// Answers the media query for phones, and returns a way to change the answer.
function onPhone() {
  let matches = true
  const listeners = new Set<() => void>()
  jest.spyOn(window, 'matchMedia').mockImplementation(
    (media) =>
      ({
        media,
        get matches() {
          return matches && media === '(max-width: 640px)'
        },
        addEventListener: (_: string, listener: () => void) =>
          media === '(max-width: 640px)' && listeners.add(listener),
        removeEventListener: (_: string, listener: () => void) =>
          listeners.delete(listener),
      } as unknown as MediaQueryList)
  )
  return {
    widen: () =>
      act(() => {
        matches = false
        listeners.forEach((listener) => listener())
      }),
  }
}

describe('the page behind the dock on a phone', () => {
  const isLocked = () => document.body.style.overflow === 'hidden'
  const open = () =>
    act(() => {
      openReplyDock(toBob)
      useReplyDock.setState({ draft: null })
    })

  afterEach(() => jest.restoreAllMocks())

  it('is locked while the dock is open, and scrolls while it is minimised', () => {
    onPhone()
    render(<ReplyDock />)
    expect(isLocked()).toBe(false)

    open()
    expect(isLocked()).toBe(true)
    minimise()
    expect(isLocked()).toBe(false)
    fireEvent.click(bar('Reply to bob'))
    expect(isLocked()).toBe(true)
  })

  it('scrolls again once the dock closes', () => {
    onPhone()
    render(<ReplyDock />)
    open()

    act(() => useReplyDock.getState().close())

    expect(isLocked()).toBe(false)
  })

  it('scrolls again if the forum goes away with the dock open', () => {
    onPhone()
    const { unmount } = render(<ReplyDock />)
    open()

    unmount()

    expect(isLocked()).toBe(false)
  })

  it('scrolls again if the window gets wider', () => {
    const { widen } = onPhone()
    render(<ReplyDock />)
    open()

    widen()

    expect(isLocked()).toBe(false)
  })

  it('always scrolls on a wider screen', () => {
    render(<ReplyDock />)
    open()

    expect(isLocked()).toBe(false)
  })
})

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
  expect(isMinimised()).toBe(false)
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

  expect(isMinimised()).toBe(false)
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
