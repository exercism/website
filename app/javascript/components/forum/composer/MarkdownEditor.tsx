import React, {
  Component,
  Suspense,
  lazy,
  useState,
  type ReactNode,
} from 'react'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import type { MarkdownEditorProps } from './CodeMirrorEditor'
import { EditorBox } from './EditorBox'
import { EditorToolbar } from './EditorToolbar'
import { loadPreviewRenderer } from './MarkdownPreview'
import box from './EditorBox.module.css'
// The frame lays the text out where the editor will show it.
import editor from './CodeMirrorEditor.module.css'
import styles from './MarkdownEditor.module.css'

export type { MarkdownEditorProps }

/**
 * The composer's editor. CodeMirror is large and only a composer needs it, so
 * it is its own chunk: forum pages load without it, and it loads the first
 * time a composer opens (or sooner, from preloadMarkdownEditor). Until then the
 * composer shows the editor's frame with the text in it, so nothing moves when
 * the editor arrives.
 */
export function MarkdownEditor(props: MarkdownEditorProps) {
  // A new attempt makes a new lazy component, as React keeps a failed one.
  const [attempt, setAttempt] = useState(0)
  const [Editor, setEditor] = useState(() => lazy(loadEditor))

  const retry = () => {
    editorModule = null
    setEditor(() => lazy(loadEditor))
    setAttempt((n) => n + 1)
  }

  return (
    <LoadErrorBoundary key={attempt} onRetry={retry}>
      <Suspense fallback={<EditorFrame {...props} />}>
        <Editor {...props} />
      </Suspense>
    </LoadErrorBoundary>
  )
}

let editorModule: ReturnType<typeof importEditor> | null = null

function importEditor() {
  return import('./CodeMirrorEditor')
}

function loadEditor() {
  editorModule ??= importEditor()
  return editorModule
}

// Starts loading the editor before a composer opens, such as when the pointer
// reaches a Reply or New thread link. Loading it twice costs nothing.
export function preloadMarkdownEditor(): void {
  // The preview's renderer comes too.
  loadPreviewRenderer().catch(() => {})
  loadEditor().catch(() => {
    // A failed preload is retried when the composer opens.
    editorModule = null
  })
}

// The editor's frame while CodeMirror loads: the toolbar, not yet usable, and
// the text or the placeholder where the editor will be.
function EditorFrame({ value, placeholder, preview }: MarkdownEditorProps) {
  const noop = () => {}
  return (
    <EditorBox
      busy
      preview={preview}
      toolbar={
        <EditorToolbar
          active={[]}
          onFormat={noop}
          onImage={noop}
          onDate={noop}
          dateOpen={false}
          disabled
        />
      }
    >
      <div className={editor.inputWrap}>
        <div className={`${editor.host} ${styles.loading}`}>
          {value ? (
            <p className={styles.loadingText}>{value}</p>
          ) : (
            <p className={styles.loadingPlaceholder}>{placeholder}</p>
          )}
        </div>
      </div>
    </EditorBox>
  )
}

interface BoundaryProps {
  onRetry: () => void
  children: ReactNode
}

// If the editor's chunk can't load (offline, or a deploy replaced it), the
// composer says so and offers to try again, instead of the page failing.
class LoadErrorBoundary extends Component<BoundaryProps, { failed: boolean }> {
  state = { failed: false }

  static getDerivedStateFromError() {
    return { failed: true }
  }

  render() {
    if (!this.state.failed) {
      return this.props.children
    }
    return <LoadError onRetry={this.props.onRetry} />
  }
}

function LoadError({ onRetry }: { onRetry: () => void }) {
  const { t } = useAppTranslation(
    'components/forum/composer/MarkdownEditor.tsx'
  )
  return (
    <div className={box.box}>
      <div className={`${editor.host} ${styles.loading}`}>
        <p className={styles.loadError} role="alert">
          {t('loadFailed')}{' '}
          <button type="button" onClick={onRetry}>
            {t('tryAgain')}
          </button>
        </p>
      </div>
    </div>
  )
}
