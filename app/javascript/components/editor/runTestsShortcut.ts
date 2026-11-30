import type { KeyBinding } from '@codemirror/view'

// CodeMirror reads "Mod" as Cmd on Apple platforms and Ctrl everywhere else.
// Its defaultKeymap binds Mod-Enter to insertBlankLine, so this binding has to
// be in a keymap that takes precedence over basicSetup (the editor's own
// commands keymap does) and must return true to stop that blank line.
export const RUN_TESTS_KEY = 'Mod-Enter'

export const runTestsKeyBinding = (onRunTests: () => void): KeyBinding => ({
  key: RUN_TESTS_KEY,
  preventDefault: true,
  run: () => {
    onRunTests()
    return true
  },
})

// Mirrors how CodeMirror decides what "Mod" means, so the hint we show
// matches the key that actually works.
export const isApplePlatform = (): boolean => {
  if (typeof navigator === 'undefined') return false

  return /Mac|iPhone|iPad|iPod/.test(navigator.platform)
}

// The value for the aria-keyshortcuts attribute, which uses fixed key names.
export const runTestsAriaKeyShortcuts = (): string =>
  isApplePlatform() ? 'Meta+Enter' : 'Control+Enter'
