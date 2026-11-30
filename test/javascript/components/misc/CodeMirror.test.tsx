import React from 'react'
import { render, waitFor } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import CodeMirror from '@/components/misc/CodeMirror'
import { Keybindings, Themes } from '@/components/editor/types'

// jsdom has no layout, so give CodeMirror's measuring something to read.
beforeAll(() => {
  Range.prototype.getClientRects = () =>
    [] as unknown as ReturnType<Range['getClientRects']>
  Range.prototype.getBoundingClientRect = () =>
    ({
      x: 0,
      y: 0,
      top: 0,
      left: 0,
      bottom: 0,
      right: 0,
      width: 0,
      height: 0,
    } as DOMRect)
})

function renderEditor(keybindings: Keybindings) {
  return (
    <CodeMirror
      value="hello"
      language="plaintext"
      theme={Themes.LIGHT}
      commands={[]}
      wrap
      useSoftTabs={false}
      isTabCaptured
      tabSize={2}
      editorDidMount={() => null}
      keybindings={keybindings}
    />
  )
}

function pressTab(container: HTMLElement) {
  container.querySelector('.cm-content')!.dispatchEvent(
    new KeyboardEvent('keydown', {
      key: 'Tab',
      keyCode: 9,
      bubbles: true,
      cancelable: true,
    })
  )
}

const announcement = (container: HTMLElement) =>
  container.querySelector('.cm-a11y-panel')?.textContent

test('loads vim only when it is chosen', async () => {
  const { container, rerender } = render(renderEditor(Keybindings.DEFAULT))

  expect(container.querySelector('.cm-vimMode')).toBeNull()

  rerender(renderEditor(Keybindings.VIM))
  await waitFor(() => {
    expect(container.querySelector('.cm-vimMode')).toBeInTheDocument()
  })

  rerender(renderEditor(Keybindings.DEFAULT))
  await waitFor(() => {
    expect(container.querySelector('.cm-vimMode')).toBeNull()
  })
})

test('loads emacs when it is chosen', async () => {
  const { container } = render(renderEditor(Keybindings.EMACS))

  await waitFor(() => {
    expect(container.querySelector('.cm-emacsMode')).toBeInTheDocument()
  })
})

test('tells screen-reader users how to leave the editor', () => {
  const { container } = render(renderEditor(Keybindings.DEFAULT))

  pressTab(container)

  expect(announcement(container)).toBe(
    'Press Escape then Tab to exit the editor'
  )
})

test('tells vim users to press Escape twice', async () => {
  const { container } = render(renderEditor(Keybindings.VIM))
  await waitFor(() => {
    expect(container.querySelector('.cm-vimMode')).toBeInTheDocument()
  })

  pressTab(container)

  expect(announcement(container)).toBe(
    'Press Escape twice then Tab to exit the editor'
  )
})
