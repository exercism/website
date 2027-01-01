import { useEffect, useRef } from 'react'
import { DiscussionPostChannel } from '../../../../channels/discussionPostChannel'

export const useChannel = (
  discussionUuid: string,
  onReceive: () => void
): void => {
  const onReceiveRef = useRef(onReceive)
  onReceiveRef.current = onReceive

  useEffect(() => {
    const channel = new DiscussionPostChannel(
      { discussionUuid: discussionUuid },
      () => onReceiveRef.current()
    )

    return () => {
      channel.disconnect()
    }
  }, [discussionUuid])
}
