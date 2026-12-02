import React from 'react'
import { fireEvent, render, screen } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import { TaskHintsModal } from '../../../../app/javascript/components/modals/TaskHintsModal'

test('task hints are shown', async () => {
  render(
    <div>
      <TaskHintsModal
        task={{
          title: 'Do complex task',
          hints: ['Really you should!', 'I am sure'],
        }}
        open={true}
        ariaHideApp={false}
      />
    </div>
  )

  expect(screen.getByText('Really you should!')).toBeVisible()
  expect(screen.getByText('I am sure')).toBeVisible()
})
