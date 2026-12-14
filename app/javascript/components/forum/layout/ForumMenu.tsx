import React from 'react'
import { usePanel } from '@/hooks/use-panel'
import { openShortcutsList } from '@/hooks/forum/use-forum-shortcuts'
import { useViewer } from '@/hooks/forum/use-viewer'
import { threadListPath } from '@/utils/forum/urls'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { KebabIcon, KeyboardIcon } from '../icons'
import styles from './ForumMenu.module.css'

// The forum's "more" menu, beside Start new thread: the reader's own lists
// and the keyboard shortcuts.
export function ForumMenu(): JSX.Element {
  const { t } = useAppTranslation('components/forum/layout/ForumMenu.tsx')
  const viewer = useViewer()
  const { open, setOpen, buttonAttributes, panelAttributes } = usePanel({
    placement: 'bottom-end',
    offset: 4,
  })

  return (
    <div className={styles.menu}>
      <button
        type="button"
        {...buttonAttributes}
        className={styles.button}
        aria-label={t('more')}
        aria-haspopup="menu"
        aria-expanded={open}
        onClick={() => setOpen(!open)}
      >
        <KebabIcon />
      </button>
      {open && (
        <div
          {...panelAttributes}
          className={styles.panel}
          role="menu"
          onKeyDown={(event) => event.key === 'Escape' && setOpen(false)}
        >
          {viewer && (
            <a role="menuitem" href={threadListPath({ mine: ['watching'] })}>
              {t('watchingThreads')}
            </a>
          )}
          {viewer && <hr />}
          <button
            type="button"
            role="menuitem"
            onClick={() => {
              setOpen(false)
              openShortcutsList()
            }}
          >
            <KeyboardIcon className={styles.icon} />
            {t('keyboardShortcuts')}
          </button>
        </div>
      )}
    </div>
  )
}
