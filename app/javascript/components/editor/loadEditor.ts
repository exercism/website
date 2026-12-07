import type CodeMirrorComponent from '@/components/misc/CodeMirror'
import { loadLanguage } from '@/components/misc/CodeMirror/languages'
import { importWithRetry } from '@/utils/lazy-with-retry'

type CodeMirror = typeof CodeMirrorComponent

let codeMirror: CodeMirror | undefined

export const loadedCodeMirror = (): CodeMirror | undefined => codeMirror

export const loadCodeMirror = (): Promise<{ default: CodeMirror }> =>
  import('@/components/misc/CodeMirror').then((module) => {
    codeMirror = module.default
    return module
  })

// The editor page keeps its skeleton up until the editor can draw its first
// screen, so it loads the editor, CodeMirror and the track's language all at
// once. If the editor or CodeMirror fails to load, the page's error boundary
// handles it. If only the language fails, the editor shows its code without
// highlighting.
export const loadEditor = async (
  language: string
): Promise<typeof import('@/components/Editor')> => {
  const [editor] = await Promise.all([
    importWithRetry(() => import('@/components/Editor')),
    importWithRetry(loadCodeMirror),
    importWithRetry(() => loadLanguage(language)).catch(() => undefined),
  ])

  return editor
}
