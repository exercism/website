import { renderHook } from '@testing-library/react'
import { useChannel } from '@/components/mentoring/discussion/discussion-post-list/use-channel'
import consumer from '@/utils/action-cable-consumer'

test('keeps one subscription when the handler changes', () => {
  const create = jest
    .spyOn(consumer.subscriptions, 'create')
    .mockReturnValue({ unsubscribe: jest.fn() } as never)
  const first = jest.fn()
  const second = jest.fn()
  const { rerender } = renderHook(
    ({ onReceive }) => useChannel('discussion-uuid', onReceive),
    { initialProps: { onReceive: first } }
  )

  rerender({ onReceive: second })
  const { received } = create.mock.calls[0][1] as { received: () => void }
  received()

  expect(create).toHaveBeenCalledTimes(1)
  expect(first).not.toHaveBeenCalled()
  expect(second).toHaveBeenCalledTimes(1)
})
