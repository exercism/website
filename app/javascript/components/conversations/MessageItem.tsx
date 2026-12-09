import React, { useState } from 'react'
import { Avatar } from '@/components/common/Avatar'
import { LocalTime } from '@/inertia/BrowserOnly'
import { useConversationRequest } from '@/hooks/conversations/use-conversation-request'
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
  const { isSending, error, send } = useConversationRequest(copy.error)

  const remove = async () => {
    if (!message.links || !window.confirm(copy.confirmDelete)) return

    const response = await send(message.links.self, 'DELETE')
    if (response) onDeleted(message.id)
  }

  return (
    <article className={styles.message} id={`message-${message.id}`}>
      <Avatar src={message.author.avatarUrl} handle={message.author.handle} />
      <div className={styles.messageBody}>
        <header className={styles.messageHeader}>
          {message.author.profileUrl ? (
            <a href={message.author.profileUrl} className={styles.author}>
              @{message.author.handle}
            </a>
          ) : (
            <span className={styles.author}>@{message.author.handle}</span>
          )}
          <LocalTime dateTime={message.createdAt} format="dateTime" />
          {message.editedAt ? (
            <span className={styles.edited}>({copy.edited})</span>
          ) : null}
          {message.isOwn && !isEditing ? (
            <span className={styles.messageActions}>
              <button
                type="button"
                disabled={isSending}
                onClick={() => setIsEditing(true)}
              >
                {copy.edit}
              </button>
              <button type="button" disabled={isSending} onClick={remove}>
                {copy.delete}
              </button>
            </span>
          ) : null}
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
          <div
            className="c-textual-content --small"
            dangerouslySetInnerHTML={{ __html: message.contentHtml }}
          />
        )}
        {error ? <p className={styles.error}>{error}</p> : null}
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
      <div className={styles.actions}>
        <button
          type="submit"
          className="btn-primary btn-s"
          disabled={isSending || content.trim() === ''}
        >
          {copy.save}
        </button>
        <button type="button" className="btn-default btn-s" onClick={onCancel}>
          {copy.cancel}
        </button>
      </div>
    </form>
  )
}
