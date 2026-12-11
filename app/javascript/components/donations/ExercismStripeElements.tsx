import React, { useMemo } from 'react'
import {
  BaseStripeElementsOptions,
  StripeElementsOptions,
} from '@stripe/stripe-js'
import { Elements } from '@stripe/react-stripe-js'
import { useStripeFormTheme } from './stripe-form/useStripeFormTheme'
import { useLazyLoadStripe } from './stripe-form/useLazyLoadStripe'

const lightColors = {
  colorPrimary: '#130B43',
  colorText: '#130B43',
  colorBackground: '#FBFCFE',
}

const darkColors = {
  colorPrimary: '#f0f3f9',
  colorText: '#f0f3f9',
  colorBackground: '#211D2F',
}

const matrixColors = {
  colorPrimary: '#00FF41',
  colorText: '#E6FFEC',
  colorBackground: '#030604',
  colorTextPlaceholder: '#6A9A77',
}

const pinkColors = {
  colorPrimary: '#DA1884',
  colorText: '#4A0A33',
  colorBackground: '#FFFFFF',
  colorTextPlaceholder: '#93507B',
}

const paperColors = {
  colorPrimary: '#234A7D',
  colorText: '#1F1C18',
  colorBackground: '#FDFBF5',
  colorTextPlaceholder: '#6F675B',
}

const amberColors = {
  colorPrimary: '#FFB000',
  colorText: '#FFF1D6',
  colorBackground: '#070502',
  colorTextPlaceholder: '#A68655',
}

const synthwaveColors = {
  colorPrimary: '#FF7EDB',
  colorText: '#FDF7FF',
  colorBackground: '#120A1C',
  colorTextPlaceholder: '#9A8AC0',
}

const COLORS = {
  light: lightColors,
  dark: darkColors,
  matrix: matrixColors,
  pink: pinkColors,
  paper: paperColors,
  amber: amberColors,
  synthwave: synthwaveColors,
}

export const appearance: BaseStripeElementsOptions['appearance'] = {
  theme: 'stripe',
  variables: {
    fontSizeBase: '16px',
    fontFamily: 'Poppins, sans-serif',
    fontSmooth: 'antialiased',
    fontWeightNormal: '500',
    colorDanger: '#D03B3B',
    colorTextPlaceholder: '#76709F',
    borderRadius: '8px',
  },
}

export const ExercismStripeElements = ({
  children,
  amount = 3200,
  mode,
}: {
  children?: React.ReactNode
  amount: number
  mode: 'subscription' | 'payment'
}): JSX.Element | null => {
  const theme = useStripeFormTheme()

  const options: StripeElementsOptions = useMemo(
    () => ({
      mode,
      amount,
      currency: 'usd',
      setup_future_usage: mode === 'subscription' ? 'off_session' : null,
      appearance: {
        ...appearance,
        variables: { ...appearance.variables, ...COLORS[theme] },
      },
      fonts: [
        {
          cssSrc:
            'https://fonts.googleapis.com/css2?family=Poppins:ital,wght@0,100;0,200;0,300;0,400;0,500;0,600;0,700;0,800;0,900;1,100;1,200;1,300;1,400;1,500;1,600;1,700;1,800;1,900&display=swap',
        },
      ],
    }),
    [mode, amount, theme]
  )

  const { stripe, error } = useLazyLoadStripe()

  if (error) return <div className="c-alert--danger my-12 mx-24">{error}</div>
  if (!stripe) return <div className="c-alert my-12 mx-24">Loading…</div>

  return (
    <Elements stripe={stripe} options={options}>
      {children}
    </Elements>
  )
}
