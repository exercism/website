import React from 'react'
import { render, waitFor } from '@testing-library/react'
import { EditorView } from '@codemirror/view'
import CodeMirror, {
  type Handler,
} from '../../../../../app/javascript/components/misc/CodeMirror'
import { runTestsKeyBinding } from '../../../../../app/javascript/components/editor/runTestsShortcut'
import { Themes } from '../../../../../app/javascript/components/editor/types'

// jsdom has no layout, so give CodeMirror's measuring something to read.
beforeAll(() => {
  const emptyRects = () => [] as unknown as DOMRectList
  const emptyRect = () => new DOMRect(0, 0, 0, 0)
  Range.prototype.getClientRects = emptyRects
  Range.prototype.getBoundingClientRect = emptyRect
})

const renderEditor = (onRunTests?: () => void) => {
  let handler: Handler | undefined

  const { container } = render(
    <CodeMirror
      value="hello"
      language="plaintext"
      theme={Themes.LIGHT}
      commands={onRunTests ? [runTestsKeyBinding(onRunTests)] : []}
      wrap={false}
      useSoftTabs={true}
      isTabCaptured={false}
      tabSize={2}
      editorDidMount={(h) => (handler = h)}
    />
  )

  const content = container.querySelector('.cm-content') as HTMLElement
  const view = EditorView.findFromDOM(content)!

  return { content, view, getValue: () => handler!.getValue() }
}

const pressModEnter = (target: HTMLElement) => {
  // jsdom's navigator.platform is empty, so CodeMirror reads "Mod" as Ctrl.
  const event = new KeyboardEvent('keydown', {
    key: 'Enter',
    keyCode: 13,
    ctrlKey: true,
    bubbles: true,
    cancelable: true,
  })
  target.dispatchEvent(event)

  return event
}

test('Mod-Enter runs the tests instead of inserting a blank line', async () => {
  const onRunTests = jest.fn()
  const { content, view, getValue } = renderEditor(onRunTests)

  await waitFor(() => expect(view.state.doc.toString()).toEqual('hello'))
  view.dispatch({ selection: { anchor: 2 } })

  const event = pressModEnter(content)

  expect(onRunTests).toHaveBeenCalledTimes(1)
  expect(event.defaultPrevented).toBe(true)
  expect(getValue()).toEqual('hello')
})

test('without the binding, Mod-Enter inserts a blank line', async () => {
  // Shows the first test is meaningful: basicSetup does bind Mod-Enter here.
  const { content, view, getValue } = renderEditor()

  await waitFor(() => expect(view.state.doc.toString()).toEqual('hello'))
  view.dispatch({ selection: { anchor: 2 } })

  pressModEnter(content)

  expect(getValue()).toEqual('hello\n')
})

test('the binding reports the key as handled', () => {
  const onRunTests = jest.fn()
  const binding = runTestsKeyBinding(onRunTests)

  expect(binding.key).toEqual('Mod-Enter')
  expect(binding.run!({} as EditorView)).toBe(true)
  expect(onRunTests).toHaveBeenCalledTimes(1)
})
