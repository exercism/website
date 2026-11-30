import { Compartment, Extension, Prec } from '@codemirror/state'
import { EditorView } from '@codemirror/view'
import { Keybindings } from '../../editor/types'

// Holds the student's chosen keybindings (vim, emacs, or nothing). It is kept
// apart from the compartment for the editor's own commands so either can be
// reconfigured without touching the other.
const compartment = new Compartment()

// Vim and emacs both have to see keys before the other keymaps do, so the
// compartment sits at the highest precedence.
export const keybindingsCompartment = (): Extension =>
  Prec.highest(compartment.of([]))

export const reconfigureKeybindings = (extension: Extension) =>
  compartment.reconfigure(extension)

// The minimal slice of @replit/codemirror-vim's state that we read.
type VimState = { insertMode?: boolean }
type GetCM = (
  view: EditorView
) => { state: { vim?: VimState | null } } | null | undefined

// Screen-reader users leave the editor with Escape then Tab: CodeMirror lets
// the next Tab move focus when no handler has claimed the Escape. Vim claims
// the Escape that leaves insert or visual mode, and may claim others (with
// several cursors, say), and any Escape it claims would trap the student.
// So whenever vim is not in insert mode we turn on the same short-lived Tab
// focus mode CodeMirror would have, and still let vim see the key (so it can
// cancel a pending command or leave visual mode). From insert mode, the first
// Escape returns to normal mode and the second arms the exit, so Escape,
// Escape, Tab always leaves the editor, which is what the screen-reader
// prompt tells vim users.
//
// This is an observer, so it runs before every handler and sees vim's mode as
// it was before the key was handled.
export const TAB_FOCUS_TIMEOUT = 2000

export function vimEscapeExit(getCM: GetCM): Extension {
  return EditorView.domEventObservers({
    keydown(event, view) {
      if (event.key !== 'Escape' || hasModifier(event)) return

      const vim = getCM(view)?.state.vim
      if (vim && vim.insertMode) return

      view.setTabFocusMode(TAB_FOCUS_TIMEOUT)
    },
  })
}

function hasModifier(event: KeyboardEvent) {
  return event.ctrlKey || event.metaKey || event.altKey || event.shiftKey
}

// Load the keybinding packages on demand, so only students who pick vim or
// emacs download them.
export const loadKeybindings = async (
  keybindings: Keybindings
): Promise<Extension> => {
  switch (keybindings) {
    case Keybindings.VIM: {
      const { vim, getCM } = await import('@replit/codemirror-vim')
      return [vimEscapeExit(getCM), vim()]
    }
    case Keybindings.EMACS: {
      // Emacs mode leaves Escape unhandled, so CodeMirror's own Escape then
      // Tab exit keeps working without help.
      const { emacs } = await import('@replit/codemirror-emacs')
      return emacs()
    }
    default:
      return []
  }
}
