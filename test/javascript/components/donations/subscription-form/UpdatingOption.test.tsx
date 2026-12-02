import React from 'react'
import { render, screen, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import currency from 'currency.js'
import { UpdatingOption } from '@/components/donations/subscription-form/form-options/UpdatingOption'
import { TestQueryCache } from '../../../support/TestQueryCache'

const renderOption = () =>
  render(
    <TestQueryCache queryClient={null}>
      <UpdatingOption
        amount={currency(10)}
        updateLink="/update"
        onClose={() => null}
      />
    </TestQueryCache>
  )

test('shows the new monthly amount in bold, not as raw HTML', () => {
  renderOption()

  const footnote = screen.getByText(/start being charged/)
  expect(footnote).toHaveTextContent(
    "You'll start being charged $10.00 per month, on your next billing date."
  )
  expect(footnote).not.toHaveTextContent('<strong>')
  expect(within(footnote).getByText('$10.00 per month').tagName).toBe('STRONG')
})

test('thanks the donor after a space when the amount goes up', async () => {
  renderOption()

  const input = screen.getByRole('spinbutton')
  await userEvent.clear(input)
  await userEvent.type(input, '20')

  expect(screen.getByText(/start being charged/)).toHaveTextContent(
    'on your next billing date. Thank you for increasing your donation!'
  )
})
