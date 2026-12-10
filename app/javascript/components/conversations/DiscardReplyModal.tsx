import React from 'react'
import { Modal } from '@/components/modals/Modal'
import theme from '../forum/layout/ForumTheme.module.css'
import { TrashLinesIcon } from '../forum/icons'
// The forum's dialog style (forum/common/PostDialog.tsx), and its red button.
import dialog from '../forum/common/PostDialog.module.css'
import deleteStyles from '../forum/post/DeletePostModal.module.css'
import type { ConversationsCopy } from './types'

// Asks before a written reply is thrown away. Keep writing has the focus when
// it opens, so a stray Enter keeps the reply.
export function DiscardReplyModal({
  open,
  copy,
  onDiscard,
  onClose,
}: {
  open: boolean
  copy: ConversationsCopy
  onDiscard: () => void
  onClose: () => void
}): JSX.Element {
  const text = copy.discardReply

  return (
    <Modal
      open={open}
      onClose={onClose}
      className={dialog.overlay}
      ReactModalClassName={`${dialog.modal} ${theme.theme}`}
      aria={{
        labelledby: 'discard-reply-title',
        describedby: 'discard-reply-description',
      }}
    >
      <header className={dialog.header}>
        <span className={`${dialog.icon} ${dialog.red}`}>
          <TrashLinesIcon />
        </span>
        <div className={dialog.titles}>
          <h3 id="discard-reply-title" className={dialog.title}>
            {text.title}
          </h3>
        </div>
      </header>
      <p id="discard-reply-description" className={dialog.description}>
        {text.description}
      </p>
      <div className={dialog.buttons}>
        <button
          type="button"
          className="btn-default btn-s"
          autoFocus
          onClick={onClose}
        >
          {text.keep}
        </button>
        <button
          type="button"
          className={`btn-s ${deleteStyles.delete}`}
          onClick={onDiscard}
        >
          {text.discard}
        </button>
      </div>
    </Modal>
  )
}
