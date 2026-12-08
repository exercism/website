import React from 'react'
import { fireEvent, render, screen, waitFor } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import CodeMirror from '@/components/misc/CodeMirror'
import { Keybindings, Themes } from '@/components/editor/types'
import { loadLanguage } from '@/components/misc/CodeMirror/languages'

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

function renderEditor(
  keybindings: Keybindings,
  { value = 'hello', language = 'plaintext' } = {}
) {
  return (
    <CodeMirror
      value={value}
      language={language}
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

// CodeMirror wraps each highlighted token in a span inside its line.
const highlightedTokens = () =>
  // eslint-disable-next-line testing-library/no-node-access -- highlighting is only exposed as spans inside the editor's lines
  screen.getByRole('textbox').querySelectorAll('.cm-line span')

test('highlights the code in its first render once the language has loaded', async () => {
  await loadLanguage('ruby')

  render(
    renderEditor(Keybindings.DEFAULT, { value: 'def x = 1', language: 'ruby' })
  )

  expect(highlightedTokens().length).toBeGreaterThan(0)
})

test('highlights the code later if the language has not loaded', async () => {
  render(
    renderEditor(Keybindings.DEFAULT, {
      value: 'def x = 1',
      language: 'crystal',
    })
  )

  expect(highlightedTokens()).toHaveLength(0)
  await waitFor(() => {
    expect(highlightedTokens().length).toBeGreaterThan(0)
  })
})
