import { waitFor } from '@testing-library/react'

// Floating UI positions a panel asynchronously, so the render isn't complete
// until the first position has been computed.
//
// Calling:
// await awaitPopper()
// should fix it
export function awaitPopper() {
  // eslint-disable-next-line testing-library/no-wait-for-empty-callback -- the empty callback is the point: waitFor runs inside act, which flushes Floating UI's pending position update
  return waitFor(() => {})
}
