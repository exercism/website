import React from 'react'
import { act, fireEvent, render, screen, waitFor } from '@testing-library/react'
import { router } from '@inertiajs/react'
import { GoHint } from '@/components/forum/layout/GoHint'
import { ShortcutsModal } from '@/components/forum/layout/ShortcutsModal'
import {
  openShortcutsList,
  useForumShortcuts,
} from '@/hooks/forum/use-forum-shortcuts'
import { useReplyDock } from '@/hooks/forum/use-reply-dock'
import { fetchReading } from '@/utils/forum/api'
import { onEditorFocusRequest } from '@/utils/forum/editor-focus'

interface MockPage {
  component: string
  url: string
  props: Record<string, unknown>
}

const threadPage = (
  id = 7,
  meta = { currentPage: 1, totalPages: 1 }
): MockPage => ({
  component: 'Forum/Threads/Show',
  url: `/forum/t/stuck/${id}`,
  props: {
    viewer: { handle: 'alice' },
    thread: { id, slug: 'stuck' },
    posts: { results: [], meta },
  },
})

let mockPage = threadPage()
jest.mock('@inertiajs/react', () => ({
  router: { visit: jest.fn() },
  usePage: () => mockPage,
}))
jest.mock('@/utils/forum/api', () => ({ fetchReading: jest.fn() }))

const pressed = jest.fn()

function Page({ children }: { children?: React.ReactNode }) {
  const shortcuts = useForumShortcuts()
  return (
    <>
      {children}
      <ShortcutsModal {...shortcuts} />
      <GoHint isShown={shortcuts.isGoPending} />
    </>
  )
}

function Posts() {
  return (
    <>
      {[1, 2, 3].map((number) => (
        <article
          key={number}
          id={`post-${number}`}
          tabIndex={-1}
          aria-label={`Post ${number}`}
          data-shortcut-item
          data-post-number={number}
        >
          {number > 1 && (
            <button
              data-shortcut="like"
              onClick={() => pressed(`like ${number}`)}
            />
          )}
          <button
            data-shortcut="reply"
            onClick={() => pressed(`reply ${number}`)}
          />
        </article>
      ))}
      <button
        data-shortcut="reply-to-thread"
        onClick={() => pressed('reply to thread')}
      />
    </>
  )
}

function Editor() {
  const ref = React.useRef<HTMLDivElement>(null)
  React.useEffect(() => {
    if (ref.current) {
      return onEditorFocusRequest(ref.current, () => pressed('focus editor'))
    }
  })
  return <div ref={ref} data-markdown-editor />
}

const KEY_CODES: Record<string, number> = { '?': 191, '/': 191, '.': 190 }

function type(
  key: string,
  target: Element = document.activeElement ?? document.body
) {
  const shiftKey = key === '?' || key !== key.toLowerCase()
  const charCode = key.charCodeAt(0)
  const keyCode = KEY_CODES[key] ?? key.toUpperCase().charCodeAt(0)
  const down = { key, keyCode, which: keyCode, shiftKey }
  if (fireEvent.keyDown(target, down)) {
    fireEvent.keyPress(target, { key, charCode, which: charCode, shiftKey })
  }
  fireEvent.keyUp(target, down)
}

const post = (number: number) => screen.getByLabelText(`Post ${number}`)

describe('useForumShortcuts', () => {
  beforeEach(() => {
    jest.clearAllMocks()
    localStorage.clear()
    mockPage = threadPage()
    Element.prototype.scrollIntoView = jest.fn()
  })

  it('moves the focus through the posts and stops at the ends', () => {
    render(
      <Page>
        <Posts />
      </Page>
    )

    type('j')
    expect(post(1)).toHaveFocus()
    type('k')
    expect(post(1)).toHaveFocus()
    type('j')
    type('j')
    expect(post(3)).toHaveFocus()
    type('j')
    expect(post(3)).toHaveFocus()
    type('k')
    expect(post(2)).toHaveFocus()
  })

  it('starts from the post on the screen when nothing is selected', () => {
    render(
      <Page>
        <Posts />
      </Page>
    )
    const tops = { 1: -900, 2: -300, 3: 400 }
    Object.entries(tops).forEach(([number, top]) => {
      post(Number(number)).getBoundingClientRect = () => ({ top } as DOMRect)
    })

    type('j')
    expect(post(3)).toHaveFocus()
    post(3).blur()
    type('k')
    expect(post(2)).toHaveFocus()
  })

  it("presses the selected post's buttons", () => {
    render(
      <Page>
        <Posts />
      </Page>
    )

    type('l')
    expect(pressed).not.toHaveBeenCalled()

    type('j')
    type('l')
    expect(pressed).not.toHaveBeenCalled()

    type('j')
    type('l')
    expect(pressed).toHaveBeenLastCalledWith('like 2')
    type('r')
    expect(pressed).toHaveBeenLastCalledWith('reply 2')
    type('R')
    expect(pressed).toHaveBeenLastCalledWith('reply to thread')
    expect(pressed).toHaveBeenCalledTimes(3)
  })

  it('presses a button once while its key is held down', () => {
    render(
      <Page>
        <Posts />
      </Page>
    )
    post(2).focus()

    fireEvent.keyPress(post(2), {
      key: 'l',
      charCode: 108,
      which: 108,
      repeat: true,
    })

    expect(pressed).not.toHaveBeenCalled()
  })

  it('opens the selected thread', () => {
    render(
      <Page>
        <a href="#thread" data-shortcut-item onClick={() => pressed('thread')}>
          Stuck
        </a>
      </Page>
    )

    type('o')
    expect(pressed).not.toHaveBeenCalled()
    type('j')
    type('o')
    expect(pressed).toHaveBeenCalledWith('thread')
  })

  it('goes to the lists', () => {
    render(<Page />)

    type('g')
    type('h')
    expect(router.visit).toHaveBeenLastCalledWith('/forum')
    type('g')
    type('l')
    expect(router.visit).toHaveBeenLastCalledWith('/forum')
    type('g')
    type('n')
    expect(router.visit).toHaveBeenLastCalledWith('/forum?filter=new')
    type('g')
    type('u')
    expect(router.visit).toHaveBeenLastCalledWith('/forum?filter=unread')
    type('g')
    type('t')
    expect(router.visit).toHaveBeenLastCalledWith('/forum?order=top')
    expect(router.visit).toHaveBeenCalledTimes(5)
  })

  it('says which keys can follow g until the next key', () => {
    render(<Page />)

    type('g')
    expect(screen.getByRole('status')).toHaveTextContent(
      'Go to:hHomelLatestnNewuUnreadtTopjNext threadkPrevious thread'
    )
    type('n')
    expect(screen.queryByText('Go to:')).toBeNull()
  })

  it('goes back to the list that the reader came from', () => {
    mockPage = {
      component: 'Forum/Threads/Index',
      url: '/forum/programming/ruby?page=2',
      props: { threads: { results: [] }, threadStates: {} },
    }
    const { rerender } = render(<Page />)
    type('u')
    expect(router.visit).not.toHaveBeenCalled()

    mockPage = threadPage()
    rerender(<Page />)
    type('u')
    expect(router.visit).toHaveBeenCalledWith('/forum/programming/ruby?page=2')
  })

  it('goes to the next and previous threads in the last list', () => {
    const { rerender } = render(
      <Page>
        <Posts />
      </Page>
    )
    // With no list, g j goes nowhere, and j doesn't select a post either.
    type('g')
    type('j')
    expect(router.visit).not.toHaveBeenCalled()
    expect(post(1)).not.toHaveFocus()

    mockPage = {
      component: 'Forum/Threads/Index',
      url: '/forum',
      props: {
        threads: {
          results: [
            { id: 5, slug: 'loops' },
            { id: 7, slug: 'stuck' },
            { id: 9, slug: 'bob' },
          ],
        },
        threadStates: {
          9: {
            lastReadPostNumber: 3,
            hasNewerPosts: true,
            isNew: false,
            unreadCount: 2,
          },
        },
      },
    }
    rerender(<Page />)
    type('g')
    type('k')
    expect(router.visit).toHaveBeenLastCalledWith('/forum/t/loops/5')

    mockPage = threadPage(7)
    rerender(<Page />)
    type('g')
    type('j')
    expect(router.visit).toHaveBeenLastCalledWith('/forum/t/bob/9/4')
    type('g')
    type('k')
    expect(router.visit).toHaveBeenLastCalledWith('/forum/t/loops/5')

    mockPage = threadPage(9)
    rerender(<Page />)
    type('g')
    type('j')
    expect(router.visit).toHaveBeenCalledTimes(3)

    // A thread from somewhere else goes to the list's first thread.
    mockPage = threadPage(12)
    rerender(<Page />)
    type('g')
    type('j')
    expect(router.visit).toHaveBeenLastCalledWith('/forum/t/loops/5')
  })

  it('goes to the first unread post', async () => {
    jest.mocked(fetchReading).mockResolvedValue(1)
    render(
      <Page>
        <Posts />
      </Page>
    )

    type('L')
    await waitFor(() => expect(post(2)).toHaveFocus())
    expect(fetchReading).toHaveBeenCalledWith(7)
    expect(router.visit).not.toHaveBeenCalled()
  })

  it('goes to the last post once everything is read', async () => {
    jest.mocked(fetchReading).mockResolvedValue(3)
    render(
      <Page>
        <Posts />
      </Page>
    )

    type('L')
    await waitFor(() => expect(post(3)).toHaveFocus())
  })

  it('opens the page of the thread that has the first unread post', async () => {
    jest.mocked(fetchReading).mockResolvedValue(3)
    mockPage = threadPage(7, { currentPage: 1, totalPages: 2 })
    render(
      <Page>
        <Posts />
      </Page>
    )

    type('L')
    await waitFor(() =>
      expect(router.visit).toHaveBeenCalledWith('/forum/t/stuck/7/4')
    )
  })

  it('shows the new and updated threads', () => {
    const { rerender } = render(<Page />)
    type('.')

    rerender(
      <Page>
        <button data-shortcut="show-new" onClick={() => pressed('show')} />
      </Page>
    )
    type('.')
    expect(pressed).toHaveBeenCalledTimes(1)
    expect(pressed).toHaveBeenCalledWith('show')
  })

  it('goes back to the reply in the dock', () => {
    render(
      <Page>
        <Posts />
        <section data-reply-dock>
          <Editor />
        </section>
      </Page>
    )

    type('j')
    type('C')
    expect(pressed).toHaveBeenCalledWith('focus editor')
  })

  it('brings the dock back if it is minimised', () => {
    useReplyDock.setState({ isMinimised: true })
    render(<Page />)

    type('C')

    expect(useReplyDock.getState().isMinimised).toBe(false)
  })

  it('ignores keys in a field and in the composer', () => {
    render(
      <Page>
        <Posts />
        <input aria-label="Title" />
        <section data-reply-dock>
          <button>Bold</button>
        </section>
      </Page>
    )

    type('R', screen.getByLabelText('Title'))
    type('R', screen.getByText('Bold'))

    expect(pressed).not.toHaveBeenCalled()
  })

  it('leaves the browser its own shortcuts', () => {
    render(<Page />)

    const isLeft = fireEvent.keyDown(document.body, {
      key: 'r',
      keyCode: 82,
      which: 82,
      metaKey: true,
      shiftKey: true,
    })

    expect(isLeft).toBe(true)
  })

  it('lists the shortcuts, and ignores them while the list is open', () => {
    render(
      <Page>
        <Posts />
      </Page>
    )

    type('?')
    expect(
      screen.getByRole('dialog', { name: 'Keyboard shortcuts' })
    ).toBeInTheDocument()
    type('R', document.body)
    expect(pressed).not.toHaveBeenCalled()
  })

  it('turns the shortcuts off and on, and remembers the choice', () => {
    const { unmount } = render(
      <Page>
        <Posts />
      </Page>
    )
    const toggle = () => {
      fireEvent.click(
        screen.getByRole('switch', { name: 'Use keyboard shortcuts' })
      )
      fireEvent.click(screen.getByRole('button', { name: 'Close' }))
    }

    type('?', document.body)
    toggle()
    type('R', document.body)
    expect(pressed).not.toHaveBeenCalled()

    unmount()
    render(
      <Page>
        <Posts />
      </Page>
    )
    type('R', document.body)
    expect(pressed).not.toHaveBeenCalled()
    // Turned off, ? is off too, and the Keyboard shortcuts link opens the list.
    type('?', document.body)
    expect(screen.queryByRole('switch')).toBeNull()
    act(() => openShortcutsList())

    toggle()
    type('R', document.body)
    expect(pressed).toHaveBeenCalledWith('reply to thread')
  })
})
