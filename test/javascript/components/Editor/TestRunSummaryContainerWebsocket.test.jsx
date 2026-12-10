import React, { useState } from 'react'
import { act, screen } from '@testing-library/react'
import { render } from '../../test-utils'
import { adapters } from '@rails/actioncable'
import { TestRunSummaryContainer } from '../../../../app/javascript/components/editor/testComponents/TestRunSummaryContainer'
import { TestRunStatus } from '../../../../app/javascript/components/editor/types'

jest.unmock('../../../../app/javascript/utils/action-cable-consumer')

const sentFrames = []
let socket

// Behaves like the server: it confirms a new subscription and ignores a
// subscribe for an identifier it already has, so a duplicate subscribe makes
// the ActionCable client resend it every 0.5 seconds.
class FakeWebSocket {
  static CONNECTING = 0
  static OPEN = 1
  static CLOSING = 2
  static CLOSED = 3

  constructor() {
    this.readyState = FakeWebSocket.OPEN
    this.protocol = 'actioncable-v1-json'
    this.identifiers = new Set()
    socket = this
  }

  send(data) {
    const frame = JSON.parse(data)
    sentFrames.push(frame)

    if (frame.command === 'unsubscribe') {
      this.identifiers.delete(frame.identifier)
    }
    if (frame.command !== 'subscribe' || this.identifiers.has(frame.identifier))
      return

    this.identifiers.add(frame.identifier)
    setTimeout(() =>
      this.receive({
        type: 'confirm_subscription',
        identifier: frame.identifier,
      })
    )
  }

  receive(payload) {
    this.onmessage({ data: JSON.stringify(payload) })
  }

  close() {}
}

const wait = (ms) =>
  act(() => new Promise((resolve) => setTimeout(resolve, ms)))

const queuedTestRun = {
  id: null,
  submissionUuid: 'abc',
  status: TestRunStatus.QUEUED,
  tests: [],
  links: { self: 'https://exercism.test/test_run' },
}

const Editor = () => {
  const [testRun, setTestRun] = useState(queuedTestRun)

  return (
    <TestRunSummaryContainer
      onUpdate={setTestRun}
      timeout={60000}
      testRunner={{ averageTestDuration: 3 }}
      testRun={testRun}
    />
  )
}

beforeAll(() => {
  adapters.WebSocket = FakeWebSocket
})

test('subscribes once per test run and unsubscribes when the result arrives', async () => {
  render(<Editor />)
  await wait(50)
  const identifier = sentFrames[0].identifier

  await act(async () =>
    socket.receive({
      identifier,
      message: { test_run: { ...queuedTestRun, status: TestRunStatus.PASS } },
    })
  )
  await wait(1200)

  expect(screen.getByText('All tests passed')).toBeInTheDocument()
  expect(sentFrames).toEqual([
    { command: 'subscribe', identifier },
    { command: 'unsubscribe', identifier },
  ])
}, 10000)
