import { EditorState } from '@codemirror/state'
import type { Completion, CompletionSource } from '@codemirror/autocomplete'
import { CompletionContext } from '@codemirror/autocomplete'
import { language, syntaxTree } from '@codemirror/language'
import { loadLanguageCompartment } from '@/components/misc/CodeMirror/languageCompartment'

const GO_EXERCISE = [
  'package main',
  '',
  'func Welcome(name string) string {',
  '\treturn na',
  '}',
].join('\n')

async function goState() {
  return EditorState.create({
    doc: GO_EXERCISE,
    extensions: [await loadLanguageCompartment('go')],
  })
}

// Candidates come from the sources a language registers as `autocomplete`
// language data, which is what the legacy Go stream mode was missing.
async function completionsAt(state: EditorState, pos: number) {
  const sources = state.languageDataAt<CompletionSource>('autocomplete', pos)
  const options: Completion[] = []

  for (const source of sources) {
    const result = await source(new CompletionContext(state, pos, false))

    if (result) options.push(...result.options)
  }

  return options
}

test('go suggests names declared in the file', async () => {
  const state = await goState()
  const options = await completionsAt(state, GO_EXERCISE.indexOf('na\n') + 2)

  expect(options).toContainEqual(
    expect.objectContaining({ label: 'name', type: 'var' })
  )
})

test('go parses without errors', async () => {
  const errors: string[] = []

  syntaxTree(await goState()).iterate({
    enter: (node) => {
      if (node.type.isError) errors.push(node.name)
    },
  })

  expect(errors).toEqual([])
})

test('lean uses its own grammar and parses without errors', async () => {
  const state = EditorState.create({
    doc: 'def add (a b : Nat) : Nat :=\n  a + b\n',
    extensions: [await loadLanguageCompartment('lean')],
  })
  const errors: string[] = []

  syntaxTree(state).iterate({
    enter: (node) => {
      if (node.type.isError) errors.push(node.name)
    },
  })

  expect(state.facet(language)?.name).toBe('lean')
  expect(errors).toEqual([])
})

const SQLITE_EXERCISE = [
  'UPDATE twofer',
  'SET',
  "  response = 'One for ' || CASE",
  "    WHEN input = '' THEN 'you'",
  '    ELSE input',
  "  END || ', one for me.';",
].join('\n')

async function sqliteState(doc: string) {
  return EditorState.create({
    doc,
    extensions: [await loadLanguageCompartment('sqlite')],
  })
}

test('sqlite suggests keywords', async () => {
  const doc = 'SELECT * FROM twofer WHE'
  const options = await completionsAt(await sqliteState(doc), doc.length)

  expect(options).toContainEqual(
    expect.objectContaining({ label: 'WHERE', type: 'keyword' })
  )
})

test('sqlite parses without errors', async () => {
  const errors: string[] = []

  syntaxTree(await sqliteState(SQLITE_EXERCISE)).iterate({
    enter: (node) => {
      if (node.type.isError) errors.push(node.name)
    },
  })

  expect(errors).toEqual([])
})
