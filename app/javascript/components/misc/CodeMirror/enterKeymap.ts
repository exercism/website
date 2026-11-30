import { closeCompletion, selectedCompletion } from '@codemirror/autocomplete'
import { Extension, Prec } from '@codemirror/state'
import { keymap } from '@codemirror/view'

// Enter accepts the selected completion. When that is the word already typed
// (such as `end` in Ruby), accepting it changes nothing, so the student would
// have to press Enter twice to get a new line.
export function newlineAfterCompletedWord(): Extension {
  return Prec.highest(
    keymap.of([
      {
        key: 'Enter',
        run: (view) => {
          const completion = selectedCompletion(view.state)
          if (!completion || typeof completion.apply === 'function') {
            return false
          }

          const text = completion.apply ?? completion.label
          const { head } = view.state.selection.main
          if (view.state.sliceDoc(head - text.length, head) !== text) {
            return false
          }

          // With no completion left to accept, Enter falls through to the
          // language's own binding (Elixir adds the `end` for a `do`), or to
          // a new line.
          closeCompletion(view)
          return false
        },
      },
    ])
  )
}
