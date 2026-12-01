import { EditorState, Extension } from '@codemirror/state'
import { EditorView, keymap } from '@codemirror/view'
import { insertTab } from '@codemirror/commands'
import { basicSetup } from 'codemirror'
import { vim, getCM } from '@replit/codemirror-vim'
import {
  keybindingsCompartment,
  loadKeybindings,
  reconfigureKeybindings,
  vimModeLabel,
  vimModeLabels,
} from '@/components/misc/CodeMirror/keybindingsCompartment'
import { Keybindings } from '@/components/editor/types'

// These tests drive the editor with keydown events, the way a keyboard does.
// Whether a Tab "leaves the editor" is judged the way CodeMirror decides it:
// when Tab focus mode is on, CodeMirror ignores the Tab, so the browser's
// default (moving focus) is not prevented and nothing is inserted. Otherwise
// the editor's Tab binding inserts a tab and prevents the default.

const views: EditorView[] = []

const MODE_LABELS = {
  normal: 'Normal mode',
  insert: 'Insert mode',
  visual: 'Visual mode',
  visualLine: 'Visual line mode',
  visualBlock: 'Visual block mode',
  replace: 'Replace mode',
}

// jsdom has no layout, so give CodeMirror's measuring something to read.
beforeAll(() => {
  Range.prototype.getClientRects = () =>
    [] as unknown as ReturnType<Range['getClientRects']>
  Range.prototype.getBoundingClientRect = () =>
    ({
      x: 0,
      y: 0,
      top: 0,
      left: 0,
      bottom: 0,
      right: 0,
      width: 0,
      height: 0,
    } as DOMRect)
})

afterEach(() => {
  views.forEach((view) => view.destroy())
  views.length = 0
})

async function editor(keybindings: Keybindings, override?: Extension) {
  const view = new EditorView({
    state: EditorState.create({
      doc: 'hello',
      extensions: [
        keybindingsCompartment(),
        vimModeLabels.of(MODE_LABELS),
        basicSetup,
        // The editor captures Tab by default, so Tab indents.
        keymap.of([{ key: 'Tab', run: insertTab }]),
      ],
    }),
    parent: document.body,
  })
  views.push(view)

  view.dispatch({
    effects: reconfigureKeybindings(
      override ?? (await loadKeybindings(keybindings))
    ),
  })

  return view
}

const KEY_CODES: Record<string, number> = { Escape: 27, Tab: 9 }

function press(view: EditorView, key: string) {
  const event = new KeyboardEvent('keydown', {
    key,
    keyCode:
      key.length === 1 ? key.toUpperCase().charCodeAt(0) : KEY_CODES[key],
    bubbles: true,
    cancelable: true,
  })
  view.contentDOM.dispatchEvent(event)

  return event
}

// Press Tab and report whether it left the editor.
function tabLeaves(view: EditorView) {
  const before = view.state.doc.toString()
  const event = press(view, 'Tab')

  return !event.defaultPrevented && view.state.doc.toString() === before
}

function vimInsertMode(view: EditorView) {
  return getCM(view)?.state.vim?.insertMode
}

describe('default keybindings', () => {
  test('Tab indents', async () => {
    const view = await editor(Keybindings.DEFAULT)

    expect(tabLeaves(view)).toBe(false)
  })

  test('Escape then Tab leaves the editor', async () => {
    const view = await editor(Keybindings.DEFAULT)

    press(view, 'Escape')

    expect(tabLeaves(view)).toBe(true)
  })
})

describe('vim keybindings', () => {
  test('loads vim', async () => {
    const view = await editor(Keybindings.VIM)

    expect(view.scrollDOM.classList).toContain('cm-vimMode')
  })

  test('vim on its own claims the Escape that leaves visual mode', async () => {
    const view = await editor(Keybindings.VIM, vim())

    press(view, 'v')
    press(view, 'Escape')

    expect(tabLeaves(view)).toBe(false)
  })

  test('Escape then Tab leaves the editor from visual mode', async () => {
    const view = await editor(Keybindings.VIM)

    press(view, 'v')
    press(view, 'Escape')

    expect(tabLeaves(view)).toBe(true)
  })

  test('another key between Escape and Tab cancels the exit', async () => {
    const view = await editor(Keybindings.VIM)

    press(view, 'Escape')
    press(view, 'l')

    expect(tabLeaves(view)).toBe(false)
  })

  test('Escape then Tab leaves the editor from normal mode', async () => {
    const view = await editor(Keybindings.VIM)

    expect(vimInsertMode(view)).toBeFalsy()
    press(view, 'Escape')

    expect(tabLeaves(view)).toBe(true)
  })

  test('Escape, Escape, Tab leaves the editor from insert mode', async () => {
    const view = await editor(Keybindings.VIM)

    press(view, 'i')
    expect(vimInsertMode(view)).toBe(true)

    press(view, 'Escape')
    expect(vimInsertMode(view)).toBe(false)
    press(view, 'Escape')

    expect(tabLeaves(view)).toBe(true)
  })

  test('a single Escape in insert mode only returns to normal mode', async () => {
    const view = await editor(Keybindings.VIM)

    press(view, 'i')
    press(view, 'Escape')

    expect(vimInsertMode(view)).toBe(false)
    expect(tabLeaves(view)).toBe(false)
  })

  test('vim still sees the Escape that arms the exit', async () => {
    const view = await editor(Keybindings.VIM)

    // `d` waits for a motion; Escape should cancel it, so the `w` after it
    // moves the cursor instead of deleting a word.
    press(view, 'd')
    press(view, 'Escape')
    press(view, 'w')

    expect(view.state.doc.toString()).toBe('hello')
  })
})

describe('vim status bar', () => {
  const statusBar = (view: EditorView) =>
    view.dom.querySelector('.cm-vim-panel')?.textContent
  const announcement = (view: EditorView) =>
    view.dom.querySelector('.cm-vim-mode-announcer')?.textContent

  test('shows the current mode', async () => {
    const view = await editor(Keybindings.VIM)
    expect(statusBar(view)).toContain('--NORMAL--')

    press(view, 'i')
    expect(statusBar(view)).toContain('--INSERT--')

    press(view, 'Escape')
    expect(statusBar(view)).toContain('--NORMAL--')
  })

  test('shows the keys of a command typed so far', async () => {
    const view = await editor(Keybindings.VIM)

    press(view, 'd')

    expect(statusBar(view)).toContain('d')
  })

  test('announces mode changes to screen readers', async () => {
    const view = await editor(Keybindings.VIM)
    const region = view.dom.querySelector('.cm-vim-mode-announcer')!
    expect(region.getAttribute('aria-live')).toBe('polite')
    expect(announcement(view)).toBe('')

    press(view, 'i')
    expect(announcement(view)).toBe('Insert mode')

    press(view, 'Escape')
    expect(announcement(view)).toBe('Normal mode')

    press(view, 'v')
    expect(announcement(view)).toBe('Visual mode')
  })

  test('names each mode', () => {
    expect(vimModeLabel({ mode: 'normal' }, MODE_LABELS)).toBe('Normal mode')
    expect(vimModeLabel({ mode: 'insert' }, MODE_LABELS)).toBe('Insert mode')
    expect(vimModeLabel({ mode: 'replace' }, MODE_LABELS)).toBe('Replace mode')
    expect(vimModeLabel({ mode: 'visual' }, MODE_LABELS)).toBe('Visual mode')
    expect(
      vimModeLabel({ mode: 'visual', subMode: 'linewise' }, MODE_LABELS)
    ).toBe('Visual line mode')
    expect(
      vimModeLabel({ mode: 'visual', subMode: 'blockwise' }, MODE_LABELS)
    ).toBe('Visual block mode')
  })

  test('is not shown for emacs', async () => {
    const view = await editor(Keybindings.EMACS)

    expect(statusBar(view)).toBeUndefined()
    expect(announcement(view)).toBeUndefined()
  })

  test('goes away when vim is switched off', async () => {
    const view = await editor(Keybindings.VIM)

    view.dispatch({
      effects: reconfigureKeybindings(
        await loadKeybindings(Keybindings.DEFAULT)
      ),
    })

    expect(statusBar(view)).toBeUndefined()
    expect(announcement(view)).toBeUndefined()
  })
})

describe('emacs keybindings', () => {
  test('loads emacs', async () => {
    const view = await editor(Keybindings.EMACS)

    expect(view.scrollDOM.classList).toContain('cm-emacsMode')
  })

  test('Escape then Tab leaves the editor', async () => {
    const view = await editor(Keybindings.EMACS)

    press(view, 'Escape')

    expect(tabLeaves(view)).toBe(true)
  })
})

test('switching back to the default keybindings removes vim', async () => {
  const view = await editor(Keybindings.VIM)

  view.dispatch({
    effects: reconfigureKeybindings(await loadKeybindings(Keybindings.DEFAULT)),
  })

  expect(view.scrollDOM.classList).not.toContain('cm-vimMode')
})
