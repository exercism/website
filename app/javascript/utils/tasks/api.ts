import { sendRequest } from '@/utils/send-request'

// Watches or unwatches a task, and returns whether the viewer now watches it.
export async function setTaskWatched(
  uuid: string,
  watch: boolean
): Promise<boolean> {
  const { fetch } = sendRequest({
    endpoint: `/api/v2/tasks/${uuid}/watch`,
    method: watch ? 'POST' : 'DELETE',
    body: null,
  })
  const { isWatching } = (await fetch) as unknown as { isWatching: boolean }
  return isWatching
}
