import { CompletionContext, CompletionSource } from '@codemirror/autocomplete'
import {
  defaultHighlightStyle,
  ensureSyntaxTree,
  language,
  LRLanguage,
} from '@codemirror/language'
import { EditorState } from '@codemirror/state'
import { oneDarkHighlightStyle } from '@codemirror/theme-one-dark'
import { highlightTree } from '@lezer/highlight'
import { loadLanguageCompartment } from '@/components/misc/CodeMirror/languageCompartment'
import { GRAMMAR_SAMPLES } from './grammarSamples'

async function createState(slug: string, doc: string) {
  return EditorState.create({
    doc,
    extensions: [await loadLanguageCompartment(slug)],
  })
}

// The editor parses in the background, so finish the parse before reading it.
function parse(state: EditorState) {
  const tree = ensureSyntaxTree(state, state.doc.length, 10000)

  expect(tree?.length).toBe(state.doc.length)

  return tree!
}

function countHighlightClasses(
  state: EditorState,
  style: typeof defaultHighlightStyle
) {
  const classes = new Set<string>()

  highlightTree(parse(state), style, (_from, _to, className) => {
    classes.add(className)
  })

  return classes.size
}

async function labelsAfterTyping(slug: string, code: string, typed: string) {
  const pos = code.indexOf('‸') + typed.length
  const state = await createState(
    slug,
    code.replace('‸', () => typed)
  )
  parse(state)

  const labels: string[] = []
  for (const source of state.languageDataAt<CompletionSource>(
    'autocomplete',
    pos
  )) {
    const result = await source(new CompletionContext(state, pos, false))
    if (!result) continue

    const start = state.sliceDoc(result.from, pos).toLowerCase()
    labels.push(
      ...result.options
        .map((option) => option.label)
        .filter((label) => label.toLowerCase().startsWith(start))
    )
  }

  return labels
}

describe.each(GRAMMAR_SAMPLES)(
  '$slug',
  ({ slug, language: name, keyword, afterWord, declared, code }) => {
    const doc = code.replace('‸', '')

    test('uses its Lezer grammar', async () => {
      const state = await createState(slug, doc)

      expect(state.facet(language)).toBeInstanceOf(LRLanguage)
      expect(state.facet(language)?.name).toBe(name)
    })

    test('parses without errors', async () => {
      const errors: string[] = []

      parse(await createState(slug, doc)).iterate({
        enter: (node) => {
          if (node.type.isError) {
            errors.push(doc.slice(Math.max(0, node.from - 20), node.to + 20))
          }
        },
      })

      expect(errors).toEqual([])
    })

    test('is highlighted in both themes', async () => {
      const state = await createState(slug, doc)

      expect(
        countHighlightClasses(state, defaultHighlightStyle)
      ).toBeGreaterThanOrEqual(3)
      expect(
        countHighlightClasses(state, oneDarkHighlightStyle)
      ).toBeGreaterThanOrEqual(3)
    })

    test('completes a keyword', async () => {
      const [typed, label] = keyword

      expect(await labelsAfterTyping(slug, code, typed)).toContain(label)
    })

    test('completes a keyword or built-in after another word', async () => {
      const [typed, label] = afterWord

      expect(await labelsAfterTyping(slug, code, typed)).toContain(label)
    })

    test('completes a name declared in the file', async () => {
      const [typed, label] = declared

      expect(await labelsAfterTyping(slug, code, typed)).toContain(label)
    })

    // A half-typed word can look like a name that the file declares, most of
    // all when the code after it hasn't been written yet.
    test.each([
      ['the whole file', code],
      ['an unfinished file', code.slice(0, code.indexOf('‸') + 1)],
    ])('leaves out the word being typed in %s', async (_, unfinished) => {
      for (const typed of [keyword[0], afterWord[0], declared[0], 'zzqx']) {
        const word = typed.slice(typed.search(/[^\s$@%(]*$/))

        expect(await labelsAfterTyping(slug, unfinished, typed)).not.toContain(
          word
        )
      }
    })
  }
)
