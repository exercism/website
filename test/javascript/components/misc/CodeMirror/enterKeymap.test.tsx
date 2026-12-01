import React from 'react'
import {
  Completion,
  completionStatus,
  snippetCompletion,
  startCompletion,
} from '@codemirror/autocomplete'
import { language } from '@codemirror/language'
import { EditorState, Extension } from '@codemirror/state'
import { EditorView, keymap } from '@codemirror/view'
import { basicSetup } from 'codemirror'
import { render, waitFor, within } from '@testing-library/react'
import CodeMirror from '@/components/misc/CodeMirror'
import { newlineAfterCompletedWord } from '@/components/misc/CodeMirror/enterKeymap'
import { Themes } from '@/components/editor/types'

// jsdom has no layout, so give CodeMirror's measuring something to read.
beforeAll(() => {
  Range.prototype.getClientRects = () =>
    [] as unknown as ReturnType<Range['getClientRects']>
})

const OPTIONS: Completion[] = [
  { label: 'end', type: 'keyword' },
  { label: 'ensure', type: 'keyword' },
  { label: 'EndsStr', type: 'function' },
  { label: 'Integer', type: 'class' },
  { label: 'puts', type: 'function', apply: 'puts()' },
  {
    label: 'greet',
    type: 'function',
    apply: (view, _completion, from, to) => {
      view.dispatch({
        changes: { from, to, insert: 'greet("name")' },
        selection: { anchor: from + 'greet('.length },
      })
    },
  },
  snippetCompletion('while ${condition}\n\t${}\nend', {
    label: 'while',
    type: 'keyword',
  }),
]

function pressKey(view: EditorView, key: string) {
  view.contentDOM.dispatchEvent(
    new KeyboardEvent('keydown', { key, bubbles: true, cancelable: true })
  )
}

async function pressEnterOnSuggestion(
  view: EditorView,
  keysFirst: string[] = [],
  typedAfterKeys = ''
) {
  startCompletion(view)
  await waitFor(() => {
    expect(completionStatus(view.state)).toBe('active')
  })
  // CodeMirror ignores Enter for 75ms after the suggestions open.
  await new Promise((resolve) => setTimeout(resolve, 100))
  keysFirst.forEach((key) => pressKey(view, key))
  if (typedAfterKeys) {
    const { head } = view.state.selection.main
    view.dispatch({
      changes: { from: head, insert: typedAfterKeys },
      selection: { anchor: head + typedAfterKeys.length },
      userEvent: 'input.type',
    })
    await waitFor(() => {
      expect(completionStatus(view.state)).toBe('active')
    })
    await new Promise((resolve) => setTimeout(resolve, 100))
  }

  view.contentDOM.dispatchEvent(
    new KeyboardEvent('keydown', {
      key: 'Enter',
      bubbles: true,
      cancelable: true,
    })
  )
}

async function pressEnterAfterTyping(
  typed: string,
  beforeCursor = 'x = 1\n',
  afterCursor = '',
  languageExtension: Extension = [],
  keysFirst: string[] = [],
  typedAfterKeys = ''
) {
  const cursor = beforeCursor.length + typed.length
  const languageData = [
    {
      autocomplete: () => ({ from: beforeCursor.length, options: OPTIONS }),
    },
  ]
  const view = new EditorView({
    parent: document.body,
    state: EditorState.create({
      doc: beforeCursor + typed + afterCursor,
      selection: { anchor: cursor },
      extensions: [
        newlineAfterCompletedWord(),
        languageExtension,
        basicSetup,
        EditorState.languageData.of(() => languageData),
      ],
    }),
  })

  await pressEnterOnSuggestion(view, keysFirst, typedAfterKeys)

  return {
    doc: view.state.doc.toString(),
    cursor: view.state.selection.main.head,
    status: completionStatus(view.state),
  }
}

test('Enter starts a new line after a completed word', async () => {
  expect(await pressEnterAfterTyping('end')).toEqual({
    doc: 'x = 1\nend\n',
    cursor: 'x = 1\nend\n'.length,
    status: null,
  })
})

test('Enter keeps the indentation after a completed word', async () => {
  const { doc } = await pressEnterAfterTyping('end', '  ')

  expect(doc).toBe('  end\n  ')
})

test('Enter moves the rest of the line to the new line', async () => {
  const { doc } = await pressEnterAfterTyping('end', '', ' # done')

  expect(doc).toBe('end\n# done')
})

test("Enter runs the language's own binding after a completed word", async () => {
  const addEnd = keymap.of([
    {
      key: 'Enter',
      run: (view) => {
        view.dispatch(view.state.replaceSelection('\nend'))
        return true
      },
    },
  ])

  const { doc } = await pressEnterAfterTyping('end', '', '', addEnd)

  expect(doc).toBe('end\nend')
})

test('Enter accepts the suggestion for a partial word', async () => {
  const { doc, status } = await pressEnterAfterTyping('ens')

  expect(doc).toBe('x = 1\nensure')
  expect(status).toBeNull()
})

test('Enter accepts a suggestion with different capitals for a partial word', async () => {
  const { doc } = await pressEnterAfterTyping('integ')

  expect(doc).toBe('x = 1\nInteger')
})

test('Enter keeps the capitals of a whole word', async () => {
  const { doc, status } = await pressEnterAfterTyping('INTEGER')

  expect(doc).toBe('x = 1\nINTEGER\n')
  expect(status).toBeNull()
})

test('Enter starts a new line when a longer suggestion is selected', async () => {
  // EndsStr comes before end for `End`, as it does in Delphi.
  const { doc } = await pressEnterAfterTyping('End')

  expect(doc).toBe('x = 1\nEnd\n')
})

test('Enter accepts a suggestion when the typed text is the end of a longer word', async () => {
  const { doc } = await pressEnterAfterTyping('end', 'x = 1\nbl')

  expect(doc).toBe('x = 1\nblend')
})

test('Enter expands a snippet', async () => {
  const { doc } = await pressEnterAfterTyping('whi')

  expect(doc).toBe('x = 1\nwhile condition\n  \nend')
})

test('Enter inserts text that is longer than the partial word', async () => {
  const { doc } = await pressEnterAfterTyping('pu')

  expect(doc).toBe('x = 1\nputs()')
})

test('Enter runs the apply function for a partial word', async () => {
  const { doc, cursor } = await pressEnterAfterTyping('gre')

  expect(doc).toBe('x = 1\ngreet("name")')
  expect(cursor).toBe('x = 1\ngreet('.length)
})

test('Enter accepts a suggestion chosen with the arrow keys after a whole word', async () => {
  // The suggestions for `end` are end, EndsStr.
  const { doc } = await pressEnterAfterTyping(
    'end',
    'x = 1\n',
    '',
    [],
    ['ArrowDown']
  )

  expect(doc).toBe('x = 1\nEndsStr')
})

test('Enter expands a first snippet the student has moved back to', async () => {
  const { doc } = await pressEnterAfterTyping(
    'while',
    'x = 1\n',
    '',
    [],
    ['ArrowDown', 'ArrowUp']
  )

  expect(doc).toBe('x = 1\nwhile condition\n  \nend')
})

test('Enter starts a new line again once the student types after moving', async () => {
  const { doc } = await pressEnterAfterTyping(
    'en',
    'x = 1\n',
    '',
    [],
    ['ArrowDown'],
    'd'
  )

  expect(doc).toBe('x = 1\nend\n')
})

// A whole word is what the student meant, so Enter starts a new line even when
// the suggestion would expand a snippet (Ruby's `do`) or insert more text.
test.each(['while', 'puts', 'greet'])(
  'Enter starts a new line after the whole word %s',
  async (typed) => {
    const { doc, status } = await pressEnterAfterTyping(typed)

    expect(doc).toBe(`x = 1\n${typed}\n`)
    expect(status).toBeNull()
  }
)

test('the exercise editor starts a new line after a completed word', async () => {
  const { container } = render(
    <CodeMirror
      value="x = None"
      language="python"
      theme={Themes.LIGHT}
      commands={[]}
      wrap
      useSoftTabs
      isTabCaptured
      tabSize={4}
      editorDidMount={() => null}
    />
  )
  const view = EditorView.findFromDOM(
    // Other tests here leave their editors in the document.
    within(container).getByRole('textbox')
  )!
  // The language is loaded after the editor is shown.
  await waitFor(() => {
    expect(view.state.facet(language)).not.toBeNull()
  })
  view.dispatch({ selection: { anchor: view.state.doc.length } })

  await pressEnterOnSuggestion(view)

  expect(view.state.doc.toString()).toBe('x = None\n')
})
