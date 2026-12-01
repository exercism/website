import {
  closeCompletion,
  completionStatus,
  currentCompletions,
  selectedCompletion,
} from '@codemirror/autocomplete'
import {
  CharCategory,
  EditorState,
  Extension,
  Prec,
  StateEffect,
  StateField,
} from '@codemirror/state'
import { EditorView, keymap } from '@codemirror/view'

// Enter accepts the selected completion. When the student has already typed a
// whole word that is one of the suggestions (such as `end` in Ruby), they want
// a new line, not the suggestion: accepting it would change nothing, swap in a
// longer word (`EndsStr` for Delphi's `End`), change its capitals (Fortran's
// `END`) or expand a snippet (Ruby's `do |item| ... end` after `do`).
// A suggestion the student has moved to with the arrow keys is still accepted.
export function newlineAfterCompletedWord(): Extension {
  return [
    movedThroughSuggestions,
    Prec.highest(
      keymap.of([
        {
          key: 'Enter',
          run: (view) => {
            if (
              !selectedCompletion(view.state) ||
              view.state.field(movedThroughSuggestions)
            ) {
              return false
            }

            const head = view.state.selection.main.head
            const typedWholeWord = currentCompletions(view.state).some(
              (completion) => endsWithWord(view.state, head, completion.label)
            )
            if (!typedWholeWord) {
              return false
            }

            // With no completion left to accept, Enter falls through to the
            // language's own binding (Elixir adds the `end` for a `do`), or to
            // a new line.
            closeCompletion(view)
            return false
          },
        },
        ...MOVE_KEYS.map((key) => ({ key, run: noteMove })),
      ])
    ),
  ]
}

const MOVE_KEYS = ['ArrowDown', 'ArrowUp', 'PageDown', 'PageUp']

const moved = StateEffect.define<null>()

// Whether the student has moved through the suggestions since they last typed.
const movedThroughSuggestions = StateField.define<boolean>({
  create: () => false,
  update(value, transaction) {
    if (transaction.effects.some((effect) => effect.is(moved))) {
      return true
    }
    if (transaction.docChanged || !completionStatus(transaction.state)) {
      return false
    }
    return value
  },
})

// Notes the move and lets the autocomplete keymap move the selection.
function noteMove(view: EditorView): boolean {
  if (completionStatus(view.state) === 'active') {
    view.dispatch({ effects: moved.of(null) })
  }
  return false
}

// Whether the text before `pos` is `word`, ignoring case, and starts a word.
function endsWithWord(state: EditorState, pos: number, word: string): boolean {
  const from = pos - word.length
  if (word.length === 0 || from < 0) {
    return false
  }
  if (state.sliceDoc(from, pos).toLowerCase() !== word.toLowerCase()) {
    return false
  }

  const charBefore = state.sliceDoc(Math.max(0, from - 1), from)
  return (
    charBefore === '' ||
    state.charCategorizer(from)(charBefore) !== CharCategory.Word
  )
}
