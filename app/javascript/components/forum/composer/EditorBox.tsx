import React, { type ReactNode } from 'react'
import type { ComposerLayout } from '@/utils/forum/composer-layout'
import { ActionTip } from '../common/ActionTip'
import { SplitIcon, TabsIcon } from '../icons'
import { EditorHalves } from './EditorHalves'
import styles from './EditorBox.module.css'
import editor from './MarkdownEditor.module.css'

// The preview inside the editor's box.
export interface EditorPreview {
  layout: ComposerLayout
  onLayout: (layout: ComposerLayout) => void
  // Which tab is open, in the tabs layout and on a narrow screen.
  showPreview: boolean
  onShowPreview: (showPreview: boolean) => void
  content: ReactNode
}

const LAYOUTS = [
  { id: 'split', label: 'Side by side', Icon: SplitIcon },
  { id: 'tabs', label: 'Markdown and Preview tabs', Icon: TabsIcon },
] as const

/**
 * The box around the toolbar, the text and the preview. Two buttons at the end of
 * the toolbar put the preview beside the text or behind a tab.
 */
export function EditorBox({
  toolbar,
  children,
  preview,
  busy,
}: {
  toolbar: ReactNode
  children: ReactNode
  preview: EditorPreview
  busy?: boolean
}) {
  const { layout, onLayout, showPreview, onShowPreview, content } = preview
  return (
    <div
      className={`${editor.editor} ${styles.box} ${
        layout === 'split' ? styles.split : ''
      } ${showPreview ? styles.previewing : ''}`}
      aria-busy={busy}
    >
      <div className={styles.bar}>
        <div className={styles.tablist} role="tablist">
          {[false, true].map((isPreview) => (
            <button
              key={String(isPreview)}
              type="button"
              role="tab"
              aria-selected={showPreview === isPreview}
              onClick={() => onShowPreview(isPreview)}
            >
              {isPreview ? 'Preview' : 'Markdown'}
            </button>
          ))}
        </div>
        <div className={styles.tools}>{toolbar}</div>
        <div className={styles.layouts} role="group" aria-label="Layout">
          {LAYOUTS.map(({ id, label, Icon }) => (
            <ActionTip key={id} label={label}>
              <button
                type="button"
                aria-label={label}
                aria-pressed={layout === id}
                onClick={() => onLayout(id)}
              >
                <Icon />
              </button>
            </ActionTip>
          ))}
        </div>
      </div>
      <EditorHalves write={children} preview={content} />
    </div>
  )
}
