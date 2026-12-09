import React, { useState } from 'react'
import { useConversationRequest } from '@/hooks/conversations/use-conversation-request'
import type { ConversationsCopy } from './types'
import styles from './Conversations.module.css'

// Mutes or unmutes the conversation for the viewer. A muted conversation
// sends no emails and doesn't count towards the unread messages.
export function MuteToggle({
  url,
  isMuted: initiallyMuted,
  copy,
}: {
  url: string
  isMuted: boolean
  copy: ConversationsCopy
}): JSX.Element {
  const [isMuted, setIsMuted] = useState(initiallyMuted)
  const { isSending, error, send } = useConversationRequest(copy.error)

  const toggle = async () => {
    const response = await send<{ muted: boolean }>(
      url,
      isMuted ? 'DELETE' : 'POST'
    )
    if (response) setIsMuted(response.muted)
  }

  return (
    <div className={styles.mute}>
      <button
        type="button"
        className="btn-default btn-s"
        aria-pressed={isMuted}
        disabled={isSending}
        onClick={toggle}
      >
        {isMuted ? copy.unmute : copy.mute}
      </button>
      {isMuted ? <p className={styles.hint}>{copy.mutedExplanation}</p> : null}
      {error ? <p className={styles.error}>{error}</p> : null}
    </div>
  )
}
