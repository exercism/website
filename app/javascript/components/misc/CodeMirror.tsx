import React, { useState, useEffect, useRef, useMemo } from 'react'
import { EditorView, keymap, KeyBinding } from '@codemirror/view'
import { basicSetup } from 'codemirror'
import { EditorState, Compartment, StateEffect } from '@codemirror/state'
import {
  indentUnit,
  defaultHighlightStyle,
  syntaxHighlighting,
} from '@codemirror/language'
import { oneDark } from '@codemirror/theme-one-dark'

import { Keybindings, Themes } from '../editor/types'
import { loadLanguage, loadedLanguage } from './CodeMirror/languages'
import { newlineAfterCompletedWord } from './CodeMirror/enterKeymap'
import { matrix } from './CodeMirror/matrixTheme'
import { pink } from './CodeMirror/pinkTheme'
import { paper } from './CodeMirror/paperTheme'
import { amber } from './CodeMirror/amberTheme'
import { synthwave } from './CodeMirror/synthwaveTheme'
import {
  a11yExitPrompts,
  a11yTabBindingPanel,
} from './CodeMirror/a11yTabBinding'
import {
  keybindingsCompartment,
  loadKeybindings,
  reconfigureKeybindings,
  vimModeLabels,
} from './CodeMirror/keybindingsCompartment'
import { useTabBinding } from './CodeMirror/use-tab-binding'
import { useAppTranslation } from '@/i18n/useAppTranslation'

const wrapCompartment = new Compartment()
const themeCompartment = new Compartment()
const tabCaptureCompartment = new Compartment()
const keymapCompartment = new Compartment()
const readonlyCompartment = new Compartment()
const a11yExitPromptsCompartment = new Compartment()

function themeExtension(theme: Themes) {
  switch (theme) {
    case Themes.LIGHT:
      return syntaxHighlighting(defaultHighlightStyle)
    case Themes.MATRIX:
      return matrix
    case Themes.PINK:
      return pink
    case Themes.PAPER:
      return paper
    case Themes.AMBER:
      return amber
    case Themes.SYNTHWAVE:
      return synthwave
    default:
      return oneDark
  }
}

export type Handler = {
  setValue: (value: string) => void
  getValue: () => string
  focus: () => void
}
export default function CodeMirror({
  value,
  language,
  commands,
  theme,
  wrap,
  useSoftTabs,
  tabSize,
  isTabCaptured,
  editorDidMount,
  readonly = false,
  direction = 'ltr',
  keybindings = Keybindings.DEFAULT,
}: {
  value: string
  language: string
  theme: Themes
  commands: KeyBinding[]
  wrap: boolean
  useSoftTabs: boolean
  isTabCaptured: boolean
  tabSize: number
  editorDidMount: (handler: Handler) => void
  readonly?: boolean
  direction?: 'ltr' | 'inherit'
  keybindings?: Keybindings
}): JSX.Element {
  const { t } = useAppTranslation('components/misc/CodeMirror.tsx')
  const [textarea, setTextarea] = useState<HTMLDivElement | null>(null)
  const viewRef = useRef<EditorView | null>(null)

  const setValue = (text: string) => {
    if (!viewRef.current) {
      return
    }

    const transaction = viewRef.current.state.update({
      changes: {
        from: 0,
        to: viewRef.current.state.doc.length,
        insert: text,
      },
    })

    viewRef.current.dispatch(transaction)
  }

  const getValue = () => {
    return (value = viewRef.current?.state.doc.toString() || '')
  }

  // What a screen-reader user is told when they press Tab. Vim needs an extra
  // Escape to leave insert mode first (see keybindingsCompartment.ts).
  const exitPrompts = useMemo(
    () =>
      keybindings === Keybindings.VIM
        ? [
            t('exitPrompts.vim.first'),
            t('exitPrompts.vim.second'),
            t('exitPrompts.vim.third'),
            t('exitPrompts.vim.fourth'),
            t('exitPrompts.vim.fifth'),
          ]
        : [
            t('exitPrompts.default.first'),
            t('exitPrompts.default.second'),
            t('exitPrompts.default.third'),
            t('exitPrompts.default.fourth'),
            t('exitPrompts.default.fifth'),
          ],
    [keybindings, t]
  )

  const indent = useSoftTabs ? ' '.repeat(tabSize) : '\t'
  const tabBinding = useTabBinding(indent)

  useEffect(() => {
    if (!textarea) {
      return
    }

    if (viewRef.current) {
      return
    }

    // On the editor page the language has already loaded (see
    // components/editor/loadEditor.ts), so the code is highlighted from the
    // first draw.
    const languageExtension = loadedLanguage(language)

    const view = new EditorView({
      state: EditorState.create({
        doc: value,
        extensions: [
          keybindingsCompartment(),
          keymapCompartment.of(keymap.of(commands)),
          newlineAfterCompletedWord(),
          basicSetup,
          a11yTabBindingPanel(),
          a11yExitPromptsCompartment.of(a11yExitPrompts.of(exitPrompts)),
          vimModeLabels.of({
            normal: t('vimModes.normal'),
            insert: t('vimModes.insert'),
            visual: t('vimModes.visual'),
            visualLine: t('vimModes.visualLine'),
            visualBlock: t('vimModes.visualBlock'),
            replace: t('vimModes.replace'),
          }),
          tabCaptureCompartment.of(
            keymap.of(isTabCaptured ? [tabBinding] : [])
          ),
          indentUnit.of(indent),
          EditorState.tabSize.of(tabSize),
          themeCompartment.of(themeExtension(theme)),
          wrapCompartment.of(wrap ? EditorView.lineWrapping : []),
          readonlyCompartment.of([EditorView.editable.of(!readonly)]),
          ...(direction === 'ltr'
            ? [EditorView.contentAttributes.of({ dir: 'ltr' })]
            : []),
          languageExtension ?? [],
        ],
      }),
      parent: textarea,
    })

    viewRef.current = view

    editorDidMount({ setValue, getValue, focus: view.focus.bind(view) })

    if (languageExtension) return

    // Lazy-load the language extension, which allows us to import just
    // the extension's code for the current language
    loadLanguage(language).then((extension) => {
      view.dispatch({
        effects: StateEffect.appendConfig.of(extension),
      })
    })
  })

  useEffect(() => {
    if (!viewRef.current) {
      return
    }

    viewRef.current.dispatch({
      effects: wrapCompartment.reconfigure(wrap ? EditorView.lineWrapping : []),
    })
  }, [wrap])

  useEffect(() => {
    if (!viewRef.current) {
      return
    }

    viewRef.current.dispatch({
      effects: themeCompartment.reconfigure(themeExtension(theme)),
    })
  }, [theme])

  useEffect(() => {
    if (!viewRef.current) {
      return
    }

    viewRef.current.dispatch({
      effects: tabCaptureCompartment.reconfigure(
        keymap.of(isTabCaptured ? [tabBinding] : [])
      ),
    })
  }, [isTabCaptured, tabBinding])

  useEffect(() => {
    if (!viewRef.current) {
      return
    }

    viewRef.current.dispatch({
      effects: keymapCompartment.reconfigure(keymap.of(commands)),
    })
  }, [commands])

  // Vim and emacs are only downloaded once a student picks them. This runs
  // once the editor exists (textarea) and again whenever the choice changes.
  useEffect(() => {
    if (!viewRef.current) {
      return
    }

    let cancelled = false

    loadKeybindings(keybindings)
      .then((extension) => {
        if (cancelled || !viewRef.current) return

        viewRef.current.dispatch({
          effects: reconfigureKeybindings(extension),
        })
      })
      .catch(() => {
        // If the package fails to load the editor keeps its default keys.
      })

    return () => {
      cancelled = true
    }
  }, [keybindings, textarea])

  useEffect(() => {
    if (!viewRef.current) {
      return
    }

    viewRef.current.dispatch({
      effects: a11yExitPromptsCompartment.reconfigure(
        a11yExitPrompts.of(exitPrompts)
      ),
    })
  }, [exitPrompts])

  useEffect(() => {
    if (!viewRef.current) {
      return
    }

    viewRef.current.dispatch({
      effects: readonlyCompartment.reconfigure([
        EditorView.editable.of(!readonly),
      ]),
    })
  }, [readonly])

  if (value === undefined || value === null) {
    return <div className="editor" />
  }

  return <div className="editor" ref={setTextarea} />
}
