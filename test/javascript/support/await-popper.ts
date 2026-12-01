import { waitFor } from '@testing-library/react'

// Floating UI positions a panel asynchronously, so the render isn't complete
// until the first position has been computed.
//
// Calling:
// await awaitPopper()
// should fix it
export function awaitPopper() {
  return waitFor(() => {})
}
