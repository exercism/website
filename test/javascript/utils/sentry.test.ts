import { isIgnoredEvent } from '@/utils/sentry-ignored-events'
import type { ErrorEvent } from '@sentry/react'

function errorEvent(
  type: string,
  value: string,
  absPaths: string[] = []
): ErrorEvent {
  return {
    type: undefined,
    exception: {
      values: [
        {
          type,
          value,
          stacktrace: { frames: absPaths.map((abs_path) => ({ abs_path })) },
        },
      ],
    },
  }
}

test('drops Stripe destroying an Element a second time', () => {
  const event = errorEvent(
    'IntegrationError',
    'This Element has already been destroyed. Please create a new one.',
    ['https://js.stripe.com/v3']
  )

  expect(isIgnoredEvent(event)).toBe(true)
})

test('keeps our own code using a destroyed Stripe Element', () => {
  const event = errorEvent(
    'IntegrationError',
    'This Element has already been destroyed. Please create a new one.',
    ['https://assets.exercism.org/app/javascript/components/donations/Form.tsx']
  )

  expect(isIgnoredEvent(event)).toBe(false)
})

test('drops a browser refusing to autoplay a video', () => {
  const event = errorEvent(
    'NotAllowedError',
    'The play method is not allowed by the user agent or the platform in the current context, possibly because the user denied permission.'
  )

  expect(isIgnoredEvent(event)).toBe(true)
})

test('keeps other errors', () => {
  const event = errorEvent('TypeError', 'x is undefined')

  expect(isIgnoredEvent(event)).toBe(false)
})
