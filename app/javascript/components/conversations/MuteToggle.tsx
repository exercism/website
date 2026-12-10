import React, { useState } from 'react'
import { router } from '@inertiajs/react'
import { useConversationRequest } from '@/hooks/conversations/use-conversation-request'
import type { ConversationsCopy } from './types'
import { ActionTip } from '../forum/common/ActionTip'
import { BellIcon, BellOffIcon } from '../forum/icons'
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
    if (!response) return
    setIsMuted(response.muted)
    // The list beside the conversation shows which are muted, so it reloads.
    router.reload({ only: ['conversations'] })
  }

  return (
    // The bell, at the end of the conversation's header. Its tooltip says
    // what the setting does, and screen readers hear it when it changes.
    <div className={styles.mute}>
      <p className="sr-only" role="status">
        {isMuted ? copy.mutedExplanation : copy.unmutedExplanation}
      </p>
      <ActionTip
        label={isMuted ? copy.mutedExplanation : copy.unmutedExplanation}
      >
        <button
          type="button"
          className={styles.muteButton}
          aria-label={isMuted ? copy.unmute : copy.mute}
          aria-pressed={isMuted}
          disabled={isSending}
          onClick={toggle}
        >
          {isMuted ? <BellOffIcon /> : <BellIcon />}
        </button>
      </ActionTip>
      {error ? <p className={styles.error}>{error}</p> : null}
    </div>
  )
}
