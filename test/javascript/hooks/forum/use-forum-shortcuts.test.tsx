import React from 'react'
import { act, fireEvent, render, screen } from '@testing-library/react'
import { router } from '@inertiajs/react'
import { GoHint } from '@/components/forum/layout/GoHint'
import { ShortcutsModal } from '@/components/forum/layout/ShortcutsModal'
import {
  openShortcutsList,
  useForumShortcuts,
} from '@/hooks/forum/use-forum-shortcuts'

let mockPage = { component: 'Forum/Threads/Show', url: '/forum/t/stuck/7' }
jest.mock('@inertiajs/react', () => ({
  router: { visit: jest.fn() },
  usePage: () => mockPage,
}))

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
          tabIndex={-1}
          aria-label={`Post ${number}`}
          data-shortcut-item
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

const KEY_CODES: Record<string, number> = { '?': 191, '/': 191 }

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
    mockPage = { component: 'Forum/Threads/Show', url: '/forum/t/stuck/7' }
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
      'Go to:hHomelLatestnNewuUnreadtTop'
    )
    type('n')
    expect(screen.queryByText('Go to:')).toBeNull()
  })

  it('goes back to the list that the reader came from', () => {
    mockPage = {
      component: 'Forum/Threads/Index',
      url: '/forum/programming/ruby?page=2',
    }
    const { rerender } = render(<Page />)
    type('u')
    expect(router.visit).not.toHaveBeenCalled()

    mockPage = { component: 'Forum/Threads/Show', url: '/forum/t/stuck/7' }
    rerender(<Page />)
    type('u')
    expect(router.visit).toHaveBeenCalledWith('/forum/programming/ruby?page=2')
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
