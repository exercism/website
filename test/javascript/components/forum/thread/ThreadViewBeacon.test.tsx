import React from 'react'
import { render } from '@testing-library/react'
import { ThreadViewBeacon } from '@/components/forum/thread/ThreadViewBeacon'

describe('ThreadViewBeacon', () => {
  const sendBeacon = jest.fn(() => true)
  beforeAll(() => {
    Object.defineProperty(navigator, 'sendBeacon', {
      value: sendBeacon,
      configurable: true,
    })
  })

  it('counts each thread once per document load', () => {
    const { rerender, unmount } = render(<ThreadViewBeacon threadId={71} />)
    rerender(<ThreadViewBeacon threadId={71} />)
    unmount()
    render(<ThreadViewBeacon threadId={71} />)
    render(<ThreadViewBeacon threadId={72} />)

    expect(sendBeacon.mock.calls).toEqual([
      ['/api/v2/forum/threads/71/views'],
      ['/api/v2/forum/threads/72/views'],
    ])
  })
})
