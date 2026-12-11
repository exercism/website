import React from 'react'
import { fireEvent, render, screen } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import { ReplyForm } from '@/components/conversations/ReplyForm'
import { copy } from './copy'

jest.mock('@/utils/fetch-json', () => ({ fetchJSON: jest.fn() }))

const renderForm = () =>
  render(<ReplyForm url="/messages" copy={copy} onSent={jest.fn()} />)

test('Cancel asks before throwing away a written reply', () => {
  renderForm()
  const box = screen.getByLabelText(copy.replyLabel)
  fireEvent.change(box, { target: { value: 'Half a thought' } })

  fireEvent.click(screen.getByRole('button', { name: copy.cancel }))
  fireEvent.click(screen.getByRole('button', { name: copy.discardReply.keep }))
  expect(box).toHaveValue('Half a thought')

  fireEvent.click(screen.getByRole('button', { name: copy.cancel }))
  fireEvent.click(
    screen.getByRole('button', { name: copy.discardReply.discard })
  )
  expect(box).toHaveValue('')
})

test('Cancel closes an empty reply without asking', () => {
  renderForm()

  fireEvent.click(screen.getByRole('button', { name: copy.cancel }))

  expect(screen.queryByText(copy.discardReply.title)).not.toBeInTheDocument()
})
