import React from 'react'
import { renderToString } from 'react-dom/server'
import { render, screen } from '@testing-library/react'
import { useHydrated } from '@/inertia/useHydrated'

function Probe() {
  return <p>{useHydrated() ? 'hydrated' : 'not hydrated'}</p>
}

test('is false on the server', () => {
  expect(renderToString(<Probe />)).toContain('not hydrated')
})

test('turns true once the page has mounted in the browser', () => {
  render(<Probe />)

  expect(screen.getByText('hydrated')).toBeInTheDocument()
})
