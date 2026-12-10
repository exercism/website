import React, { useState } from 'react'
import { useConversationRequest } from '@/hooks/conversations/use-conversation-request'
import { MessageEditor } from './MessageEditor'
import type { ConversationMessage, ConversationsCopy } from './types'
import styles from './Conversations.module.css'

// The reply box at the bottom of a conversation. Everyone in the
// conversation can reply.
export function ReplyForm({
  url,
  copy,
  onSent,
}: {
  url: string
  copy: ConversationsCopy
  onSent: (message: ConversationMessage) => void
}): JSX.Element {
  const [content, setContent] = useState('')
  const { isSending, error, send } = useConversationRequest(copy.error)

  const canSend = content.trim() !== '' && !isSending

  const reply = async () => {
    if (!canSend) return

    const response = await send<{ message: ConversationMessage }>(url, 'POST', {
      content_markdown: content,
    })
    if (!response) return

    setContent('')
    onSent(response.message)
  }

  return (
    <form
      className={styles.reply}
      // While something is written, Send stays, even when the box isn't
      // clicked into.
      data-filled={content.trim() !== '' || undefined}
      onSubmit={(event) => {
        event.preventDefault()
        reply()
      }}
    >
      <MessageEditor
        id="conversation-reply"
        label={copy.replyLabel}
        value={content}
        placeholder={copy.replyPlaceholder}
        disabled={isSending}
        onChange={setContent}
        onSubmit={reply}
        rows={1}
      />
      {error ? <p className={styles.error}>{error}</p> : null}
      <div className={styles.actions}>
        <button type="submit" className="btn-primary btn-s" disabled={!canSend}>
          {copy.send}
        </button>
        <span className={styles.hint}>{copy.sendHint}</span>
      </div>
    </form>
  )
}
