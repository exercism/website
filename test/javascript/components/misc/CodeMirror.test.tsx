import React from 'react'
import { fireEvent, render, screen, waitFor } from '@testing-library/react'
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

function pressTab() {
  fireEvent.keyDown(screen.getByRole('textbox'), { key: 'Tab', keyCode: 9 })
}

// The vim and emacs keymaps only show up as a class CodeMirror adds to the
// editor, which has no role, label or text for an accessible query to find.
const keymapClass = (container: HTMLElement, className: string) =>
  // eslint-disable-next-line testing-library/no-node-access -- the active keymap is only exposed as a class on the editor
  container.querySelector(className)

test('loads vim only when it is chosen', async () => {
  const { container, rerender } = render(renderEditor(Keybindings.DEFAULT))

  expect(keymapClass(container, '.cm-vimMode')).toBeNull()

  rerender(renderEditor(Keybindings.VIM))
  await waitFor(() => {
    expect(keymapClass(container, '.cm-vimMode')).toBeInTheDocument()
  })

  rerender(renderEditor(Keybindings.DEFAULT))
  await waitFor(() => {
    expect(keymapClass(container, '.cm-vimMode')).toBeNull()
  })
})

test('loads emacs when it is chosen', async () => {
  const { container } = render(renderEditor(Keybindings.EMACS))

  await waitFor(() => {
    expect(keymapClass(container, '.cm-emacsMode')).toBeInTheDocument()
  })
})

test('tells screen-reader users how to leave the editor', () => {
  render(renderEditor(Keybindings.DEFAULT))

  pressTab()

  expect(
    screen.getByText('Press Escape then Tab to exit the editor')
  ).toBeInTheDocument()
})

test('tells vim users to press Escape twice', async () => {
  const { container } = render(renderEditor(Keybindings.VIM))
  await waitFor(() => {
    expect(keymapClass(container, '.cm-vimMode')).toBeInTheDocument()
  })

  pressTab()

  expect(
    screen.getByText('Press Escape twice then Tab to exit the editor')
  ).toBeInTheDocument()
})
