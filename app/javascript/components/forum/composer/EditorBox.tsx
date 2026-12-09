import React, { type ReactNode } from 'react'
import { useComposerLayout } from '@/hooks/forum/use-composer-layout'
import { useMediaQuery } from '@/hooks/use-media-query'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { ActionTip } from '../common/ActionTip'
import { SplitIcon, TabsIcon } from '../icons'
import { EditorHalves } from './EditorHalves'
import styles from './EditorBox.module.css'

// The preview to show in the editor's box.
export type EditorPreview = ReactNode

const LAYOUTS = [
  { id: 'split', Icon: SplitIcon },
  { id: 'tabs', Icon: TabsIcon },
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
  const { t } = useAppTranslation('components/forum/composer/EditorBox.tsx')
  const { layout, chooseLayout, showPreview, setShowPreview } =
    useComposerLayout()
  // A narrow screen always has the tabs (EditorBox.module.css).
  const isWide = useMediaQuery('(min-width: 960px)')
  // A hidden preview would still render on every keystroke and ask the server
  // for its render, so it is only there while it shows.
  const isPreviewShown = showPreview || (isWide && layout === 'split')
  return (
    <div
      className={`${styles.box} ${layout === 'split' ? styles.split : ''} ${
        showPreview ? styles.previewing : ''
      }`}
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
              onClick={() => setShowPreview(isPreview)}
            >
              {isPreview ? t('previewTab') : t('markdownTab')}
            </button>
          ))}
        </div>
        <div className={styles.tools}>{toolbar}</div>
        <div className={styles.layouts} role="group" aria-label={t('layout')}>
          {LAYOUTS.map(({ id, Icon }) => {
            const label =
              id === 'split' ? t('layouts.split') : t('layouts.tabs')
            return (
              <ActionTip key={id} label={label}>
                <button
                  type="button"
                  aria-label={label}
                  aria-pressed={layout === id}
                  onClick={() => chooseLayout(id)}
                >
                  <Icon />
                </button>
              </ActionTip>
            )
          })}
        </div>
      </div>
      <EditorHalves
        write={children}
        preview={isPreviewShown ? preview : null}
        isSplit={layout === 'split'}
        isPreviewing={showPreview}
      />
    </div>
  )
}
