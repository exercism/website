import { Compartment, EditorState } from '@codemirror/state'
import { EditorView } from '@codemirror/view'
import {
  a11yExitPrompts,
  a11yTabBindingPanel,
  nextPrompt,
} from '@/components/misc/CodeMirror/a11yTabBinding'

describe('nextPrompt', () => {
  const prompts = ['First', 'Second', 'Third']

  test('starts with the first prompt', () => {
    expect(nextPrompt(prompts, '')).toBe('First')
  })

  test('moves to the next prompt', () => {
    expect(nextPrompt(prompts, 'First')).toBe('Second')
  })

  test('wraps around after the last prompt', () => {
    expect(nextPrompt(prompts, 'Third')).toBe('First')
  })

  test('starts again when the current prompt is from another set', () => {
    expect(nextPrompt(prompts, 'Press Escape then Tab')).toBe('First')
  })

  test('is empty without prompts', () => {
    expect(nextPrompt([], '')).toBe('')
  })
})

describe('the screen-reader panel', () => {
  const prompts = new Compartment()
  let view: EditorView

  beforeEach(() => {
    view = new EditorView({
      state: EditorState.create({
        extensions: [
          a11yTabBindingPanel(),
          prompts.of(a11yExitPrompts.of(['Default exit'])),
        ],
      }),
      parent: document.body,
    })
  })

  afterEach(() => view.destroy())

  const insertTab = () => view.dispatch(view.state.replaceSelection('\t'))
  const announcement = () =>
    view.dom.querySelector('.cm-a11y-panel')?.textContent

  test('announces the prompt it is given when Tab is pressed', () => {
    insertTab()

    expect(announcement()).toBe('Default exit')
  })

  test('announces the new prompt once the prompts change', () => {
    view.dispatch({
      effects: prompts.reconfigure(a11yExitPrompts.of(['Vim exit'])),
    })
    insertTab()

    expect(announcement()).toBe('Vim exit')
  })
})
