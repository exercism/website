import React from 'react'
import { screen, render, waitFor } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import { Icon } from '../../../../app/javascript/components/common/Icon'

test('icon renders correctly', async () => {
  render(<Icon icon="reputation" alt="Reputation" />)

  await screen.findByRole('img')
  await screen.findByAltText('Reputation')
})
