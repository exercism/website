import React from 'react'
import { render, screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import '@testing-library/jest-dom/extend-expect'
import { MessageEditor } from '@/components/conversations/MessageEditor'

const renderEditor = (onSubmit = jest.fn(), onChange = jest.fn()) =>
  render(
    <MessageEditor
      id="editor"
      label="Message"
      value="Hi"
      placeholder="Write"
      onChange={onChange}
      onSubmit={onSubmit}
    />
  )

test('is a plain textarea with a label', () => {
  renderEditor()

  expect(screen.getByLabelText('Message').tagName).toBe('TEXTAREA')
})

test('Ctrl+Enter and Cmd+Enter submit', async () => {
  const onSubmit = jest.fn()
  renderEditor(onSubmit)
  const textarea = screen.getByLabelText('Message')

  await userEvent.type(textarea, '{ctrl}{enter}')
  await userEvent.type(textarea, '{meta}{enter}')

  expect(onSubmit).toHaveBeenCalledTimes(2)
})

test('Enter on its own starts a new line', async () => {
  const onSubmit = jest.fn()
  const onChange = jest.fn()
  renderEditor(onSubmit, onChange)

  await userEvent.type(screen.getByLabelText('Message'), '{enter}')

  expect(onSubmit).not.toHaveBeenCalled()
  expect(onChange).toHaveBeenCalledWith('Hi\n')
})
