import React from 'react'
import { act, render, screen } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import ImpactStat from '@/components/impact/stat'
import consumer from '@/utils/action-cable-consumer'

test('counts each matching metric with one subscription', () => {
  const create = jest
    .spyOn(consumer.subscriptions, 'create')
    .mockReturnValue({ unsubscribe: jest.fn() } as never)
  render(<ImpactStat metricType="sign_up_metric" initialValue={10} />)
  const { received } = create.mock.calls[0][1] as {
    received: (data: unknown) => void
  }

  act(() => received({ metric: { id: 1, type: 'sign_up_metric' } }))
  act(() => received({ metric: { id: 2, type: 'open_issue_metric' } }))
  act(() => received({ metric: { id: 3, type: 'sign_up_metric' } }))

  expect(screen.getByText('12')).toBeInTheDocument()
  expect(create).toHaveBeenCalledTimes(1)
})
