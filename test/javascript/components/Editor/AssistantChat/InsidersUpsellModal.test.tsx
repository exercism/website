import React from 'react'
import { render, screen } from '@testing-library/react'
import '@testing-library/jest-dom'
import { InsidersUpsellModal } from '@/components/editor/AssistantChat/InsidersUpsellModal'
import { useTrackPaymentPrompt } from '@/hooks/use-track-payment-prompt'

jest.mock('@/components/donations/ExercismStripeElements', () => ({
  ExercismStripeElements: ({ children }: { children: React.ReactNode }) => (
    <div data-testid="stripe-elements">{children}</div>
  ),
}))
jest.mock('@/components/donations/StripeForm', () => ({
  StripeForm: () => <div data-testid="stripe-form" />,
}))
jest.mock('@/hooks/use-track-payment-prompt', () => ({
  useTrackPaymentPrompt: jest.fn(),
}))

const config = {
  captchaRequired: false,
  recaptchaSiteKey: '',
  links: {
    insiders: '/insiders',
    paymentPending: '/payment-pending',
  },
}

test('renders the inline Stripe form', () => {
  render(<InsidersUpsellModal config={config} open={true} onClose={() => {}} />)

  expect(screen.getByTestId('stripe-form')).toBeInTheDocument()
})

test('records the payment prompt while the modal is open', () => {
  render(<InsidersUpsellModal config={config} open={true} onClose={() => {}} />)

  expect(useTrackPaymentPrompt).toHaveBeenCalledWith(
    'assistant_upsell_modal',
    true
  )
})
