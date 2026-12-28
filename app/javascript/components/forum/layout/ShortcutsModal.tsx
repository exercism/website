import React, { Fragment, useId } from 'react'
import { Modal } from '@/components/modals/Modal'
import type { ForumShortcuts } from '@/hooks/forum/use-forum-shortcuts'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { CloseIcon } from '../icons'
import dialog from '../search/SearchModal.module.css'
import controls from '../thread/ModeratorControls.module.css'
import theme from './ForumTheme.module.css'
import styles from './ShortcutsModal.module.css'

const GROUPS: {
  key: string
  shortcuts: { key: string; keys: string[]; join?: 'or' | 'then' | '+' }[]
}[] = [
  {
    key: 'moveAround',
    shortcuts: [
      { key: 'select', keys: ['j', 'k'], join: 'or' },
      { key: 'open', keys: ['Enter', 'o'], join: 'or' },
      { key: 'firstUnread', keys: ['Shift', 'l'], join: '+' },
      { key: 'back', keys: ['u'] },
      { key: 'showNew', keys: ['.'] },
      { key: 'search', keys: ['/'] },
      { key: 'help', keys: ['?'] },
    ],
  },
  {
    key: 'takePart',
    shortcuts: [
      { key: 'newThread', keys: ['c'] },
      { key: 'reply', keys: ['r'] },
      { key: 'replyToThread', keys: ['Shift', 'r'], join: '+' },
      { key: 'backToReply', keys: ['Shift', 'c'], join: '+' },
      { key: 'like', keys: ['l'] },
      { key: 'edit', keys: ['e'] },
      { key: 'quote', keys: ['q'] },
    ],
  },
  {
    key: 'goTo',
    shortcuts: [
      { key: 'home', keys: ['g', 'h'], join: 'then' },
      { key: 'latest', keys: ['g', 'l'], join: 'then' },
      { key: 'new', keys: ['g', 'n'], join: 'then' },
      { key: 'unread', keys: ['g', 'u'], join: 'then' },
      { key: 'top', keys: ['g', 't'], join: 'then' },
      { key: 'nextThread', keys: ['g', 'j'], join: 'then' },
      { key: 'previousThread', keys: ['g', 'k'], join: 'then' },
    ],
  },
]

export function ShortcutsModal({
  isOpen,
  onClose,
  isEnabled,
  onToggle,
}: ForumShortcuts) {
  const { t } = useAppTranslation('components/forum/layout/ShortcutsModal.tsx')
  const id = useId()

  return (
    <Modal
      open={isOpen}
      onClose={onClose}
      className={dialog.overlay}
      ReactModalClassName={`${dialog.modal} ${styles.modal} ${theme.theme}`}
      aria={{ labelledby: `${id}-title` }}
    >
      <header className={dialog.header}>
        <h2 id={`${id}-title`} className={dialog.title}>
          {t('title')}
        </h2>
        <button
          type="button"
          className={dialog.close}
          title={t('close')}
          aria-label={t('close')}
          onClick={onClose}
        >
          <CloseIcon />
        </button>
      </header>
      <div className={`${controls.switchRow} ${styles.toggle}`}>
        <span className={controls.switchText}>
          <span id={`${id}-switch`} className={controls.switchLabel}>
            {t('useShortcuts')}
          </span>
          <span className={`${controls.hint} ${styles.hint}`}>
            {t('useShortcutsHint')}
          </span>
        </span>
        <button
          type="button"
          role="switch"
          aria-checked={isEnabled}
          aria-labelledby={`${id}-switch`}
          className={controls.switch}
          onClick={() => onToggle(!isEnabled)}
        />
      </div>
      <div className={`${styles.groups} ${isEnabled ? '' : styles.off}`}>
        {GROUPS.map((group) => (
          <section key={group.key}>
            <h3 className={styles.heading}>{t(`groups.${group.key}`)}</h3>
            <dl>
              {group.shortcuts.map(({ key, keys, join }) => (
                <div key={key} className={styles.shortcut}>
                  <dt>
                    {keys.map((name, i) => (
                      <Fragment key={name}>
                        {i > 0 &&
                          ` ${join === '+' ? join : t(`joins.${join}`)} `}
                        <kbd>{name}</kbd>
                      </Fragment>
                    ))}
                  </dt>
                  <dd>{t(`shortcuts.${key}`)}</dd>
                </div>
              ))}
            </dl>
          </section>
        ))}
      </div>
    </Modal>
  )
}
