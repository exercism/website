import { Compartment, Extension, Facet, Prec } from '@codemirror/state'
import { EditorView, ViewPlugin } from '@codemirror/view'
import { Keybindings } from '../../editor/types'
import { srOnly } from './a11yTabBinding'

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

// What screen-reader users hear when vim changes mode. They are translated,
// so the editor supplies them through this facet.
export type VimModeLabels = {
  normal: string
  insert: string
  visual: string
  visualLine: string
  visualBlock: string
  replace: string
}

export const vimModeLabels = Facet.define<VimModeLabels, VimModeLabels | null>({
  combine: (values) => values[0] ?? null,
})

type VimModeChange = { mode: string; subMode?: string }
type VimModeListener = (change: VimModeChange) => void
type GetVimEvents = (view: EditorView) =>
  | {
      on: (type: 'vim-mode-change', listener: VimModeListener) => void
      off: (type: 'vim-mode-change', listener: VimModeListener) => void
    }
  | null
  | undefined

export function vimModeLabel(
  { mode, subMode }: VimModeChange,
  labels: VimModeLabels
): string {
  switch (mode) {
    case 'insert':
      return labels.insert
    case 'replace':
      return labels.replace
    case 'visual':
      if (subMode === 'linewise') return labels.visualLine
      if (subMode === 'blockwise') return labels.visualBlock
      return labels.visual
    default:
      return labels.normal
  }
}

const vimModeAnnouncerTheme = EditorView.baseTheme({
  '.cm-vim-mode-announcer': srOnly,
})

// Vim's status bar shows the mode, but sighted students are the only ones who
// see it change. This announces each change through a polite live region, so
// a screen-reader user always knows whether their keys will type or move.
export function vimModeAnnouncer(getCM: GetVimEvents): Extension {
  const plugin = ViewPlugin.define((view) => {
    const dom = document.createElement('div')
    dom.className = 'cm-vim-mode-announcer'
    dom.setAttribute('aria-live', 'polite')
    dom.setAttribute('aria-atomic', 'true')
    view.dom.appendChild(dom)

    const announce: VimModeListener = (change) => {
      const labels = view.state.facet(vimModeLabels)
      if (labels) dom.textContent = vimModeLabel(change, labels)
    }

    // Vim's own plugin may not exist yet when this one is created, so keep
    // trying on each update until it does.
    let cm: ReturnType<GetVimEvents> = null
    const attach = () => {
      if (cm) return

      cm = getCM(view)
      cm?.on('vim-mode-change', announce)
    }
    attach()

    return {
      update: attach,
      destroy() {
        cm?.off('vim-mode-change', announce)
        dom.remove()
      },
    }
  })

  return [vimModeAnnouncerTheme, plugin]
}

// Load the keybinding packages on demand, so only students who pick vim or
// emacs download them.
export const loadKeybindings = async (
  keybindings: Keybindings
): Promise<Extension> => {
  switch (keybindings) {
    case Keybindings.VIM: {
      const [{ vim, getCM, Vim }, { defineVisualIncrement }] =
        await Promise.all([
          import('@replit/codemirror-vim'),
          import('./vimVisualIncrement'),
        ])
      defineVisualIncrement(Vim)
      // The status bar shows the mode (--INSERT-- and so on), any keys of a
      // command typed so far, and the : command line.
      return [
        vimEscapeExit(getCM),
        vim({ status: true }),
        vimModeAnnouncer(getCM),
      ]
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
