import React from 'react'
import { render, waitFor } from '@testing-library/react'
import { insertNewlineAndIndent } from '@codemirror/commands'
import { language } from '@codemirror/language'
import { EditorView } from '@codemirror/view'
import CodeMirror from '@/components/misc/CodeMirror'
import { Themes } from '@/components/editor/types'

// jsdom has no layout, so give CodeMirror's measuring something to read.
beforeAll(() => {
  Range.prototype.getClientRects = () =>
    [] as unknown as ReturnType<Range['getClientRects']>
})

async function renderEditor(
  value: string,
  slug: string,
  useSoftTabs: boolean,
  tabSize: number
) {
  const { container } = render(
    <CodeMirror
      value={value}
      language={slug}
      theme={Themes.LIGHT}
      commands={[]}
      wrap
      useSoftTabs={useSoftTabs}
      isTabCaptured
      tabSize={tabSize}
      editorDidMount={() => null}
    />
  )
  const view = EditorView.findFromDOM(container.querySelector('.cm-editor')!)!

  // The language is loaded after the editor is shown.
  await waitFor(() => {
    expect(view.state.facet(language)).not.toBeNull()
  })
  view.dispatch({ selection: { anchor: value.length } })

  return view
}

test.each([
  ['2 spaces', true, 2, '  '],
  ['4 spaces', true, 4, '    '],
  ['8 spaces', true, 8, '        '],
  ['tabs', false, 4, '\t'],
])('Enter indents with %s', async (_, useSoftTabs, tabSize, indent) => {
  const view = await renderEditor('func f() {', 'go', useSoftTabs, tabSize)

  insertNewlineAndIndent(view)

  expect(view.state.doc.toString()).toBe(`func f() {\n${indent}`)
})

test.each([
  ['4 spaces', true, '    '],
  ['a tab', false, '\t'],
])('Tab inserts %s', async (_, useSoftTabs, indent) => {
  const view = await renderEditor('func f() {\n', 'go', useSoftTabs, 4)

  view.contentDOM.dispatchEvent(
    new KeyboardEvent('keydown', { key: 'Tab', bubbles: true })
  )

  expect(view.state.doc.toString()).toBe(`func f() {\n${indent}`)
})

test("a tab is as wide as the track's indent", async () => {
  const view = await renderEditor('', 'go', false, 8)

  expect(view.state.tabSize).toBe(8)
})
