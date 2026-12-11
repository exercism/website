import React, { useState } from 'react'
import { Avatar } from '@/components/common/Avatar'
import { RelativeTime } from '@/components/forum/common/RelativeTime'
import { useConversationRequest } from '@/hooks/conversations/use-conversation-request'
import { PencilIcon, TrashIcon, TrashLinesIcon } from '../forum/icons'
import { MarkdownContent } from '../forum/post/MarkdownContent'
import { PostDialog } from '../forum/common/PostDialog'
import deleteStyles from '../forum/post/DeletePostModal.module.css'
import { MessageEditor } from './MessageEditor'
import type { ConversationMessage, ConversationsCopy } from './types'
import styles from './Conversations.module.css'

// One message. The viewer's own messages have buttons to edit and delete
// them.
export function MessageItem({
  message,
  copy,
  onUpdated,
  onDeleted,
}: {
  message: ConversationMessage
  copy: ConversationsCopy
  onUpdated: (message: ConversationMessage) => void
  onDeleted: (id: number) => void
}): JSX.Element {
  const [isEditing, setIsEditing] = useState(false)
  const [confirmingDelete, setConfirmingDelete] = useState(false)
  const { isSending, error, send } = useConversationRequest(copy.error)

  const remove = async () => {
    setConfirmingDelete(false)
    if (!message.links) return

    const response = await send(message.links.self, 'DELETE')
    if (response) onDeleted(message.id)
  }

  return (
    <article
      className={styles.message}
      id={`message-${message.id}`}
      // The viewer's own messages darken their text on hover (see .message).
      data-own={message.isOwn || undefined}
    >
      <Avatar src={message.author.avatarUrl} handle={message.author.handle} />
      <div className={styles.messageBody}>
        <header className={styles.messageHeader}>
          {message.author.profileUrl ? (
            <a href={message.author.profileUrl} className={styles.author}>
              {message.author.handle}
            </a>
          ) : (
            <span className={styles.author}>{message.author.handle}</span>
          )}
          {message.editedAt ? (
            <span className={styles.edited}>({copy.edited})</span>
          ) : null}
          {/* Edit and Delete, left of the time, while the message is hovered.
              Others' messages have the box empty, as it pushes the time
              right. */}
          <span className={styles.messageActions}>
            {message.isOwn && !isEditing ? (
              <>
                {/* Icons only, with their names for screen readers. */}
                <button
                  type="button"
                  disabled={isSending}
                  onClick={() => setIsEditing(true)}
                  aria-label={copy.edit}
                  title={copy.edit}
                >
                  <PencilIcon />
                </button>
                <button
                  type="button"
                  className={styles.deleteAction}
                  disabled={isSending}
                  onClick={() => setConfirmingDelete(true)}
                  aria-label={copy.delete}
                  title={copy.delete}
                >
                  <TrashIcon />
                </button>
              </>
            ) : null}
          </span>
          {/* At the top right, as on a forum post. */}
          <span className={styles.messageTime}>
            <RelativeTime iso={message.createdAt} />
          </span>
        </header>

        {isEditing ? (
          <EditMessage
            message={message}
            copy={copy}
            onSaved={(updated) => {
              onUpdated(updated)
              setIsEditing(false)
            }}
            onCancel={() => setIsEditing(false)}
          />
        ) : (
          // The forum's post text: its size, spacing, code blocks and quotes.
          <MarkdownContent html={message.contentHtml} />
        )}
        {error ? <p className={styles.error}>{error}</p> : null}
        <PostDialog
          open={confirmingDelete}
          icon={<TrashLinesIcon />}
          tone="red"
          title={copy.deleteMessage.title}
          description={copy.deleteMessage.description}
          cancelLabel={copy.cancel}
          onClose={() => setConfirmingDelete(false)}
          button={
            <button
              type="button"
              className={`btn-s ${deleteStyles.delete}`}
              onClick={remove}
            >
              {copy.deleteMessage.button}
            </button>
          }
        />
      </div>
    </article>
  )
}

function EditMessage({
  message,
  copy,
  onSaved,
  onCancel,
}: {
  message: ConversationMessage
  copy: ConversationsCopy
  onSaved: (message: ConversationMessage) => void
  onCancel: () => void
}): JSX.Element {
  const [content, setContent] = useState(message.contentMarkdown || '')
  const { isSending, error, send } = useConversationRequest(copy.error)

  const save = async () => {
    if (!message.links || content.trim() === '' || isSending) return

    const response = await send<{ message: ConversationMessage }>(
      message.links.self,
      'PATCH',
      { content_markdown: content }
    )
    if (response) onSaved(response.message)
  }

  return (
    <form
      className={styles.editForm}
      onSubmit={(event) => {
        event.preventDefault()
        save()
      }}
    >
      <MessageEditor
        id={`edit-message-${message.id}`}
        label={copy.edit}
        value={content}
        placeholder={copy.replyPlaceholder}
        disabled={isSending}
        autoFocus
        onChange={setContent}
        onSubmit={save}
      />
      {error ? <p className={styles.error}>{error}</p> : null}
      {/* As in the reply box: the hint on the left, then Cancel and Save on
          the right. */}
      <div className={styles.editActions}>
        <span className={styles.hint}>{copy.saveHint}</span>
        <span className={styles.replyButtons}>
          <button
            type="button"
            className="btn-default btn-s"
            onClick={onCancel}
          >
            {copy.cancel}
          </button>
          <button
            type="submit"
            className="btn-primary btn-s"
            disabled={isSending || content.trim() === ''}
          >
            {copy.save}
          </button>
        </span>
      </div>
    </form>
  )
}
