import React from 'react'
import { fireEvent, render, screen } from '@testing-library/react'
import { EditorBox } from '@/components/forum/composer/EditorBox'

function setWide(isWide: boolean) {
  ;(window.matchMedia as jest.Mock).mockImplementation((query: string) => ({
    matches: isWide,
    media: query,
    addEventListener: jest.fn(),
    removeEventListener: jest.fn(),
  }))
}

function renderBox() {
  render(
    <EditorBox toolbar={null} preview={<p>The preview</p>}>
      <textarea aria-label="Content" />
    </EditorBox>
  )
}

beforeEach(() => localStorage.clear())

it('renders the preview beside the text on a wide screen', () => {
  setWide(true)
  renderBox()

  expect(screen.getByText('The preview')).toBeInTheDocument()
})

it('renders the preview only while its tab is open on a narrow screen', () => {
  setWide(false)
  renderBox()
  expect(screen.queryByText('The preview')).toBeNull()

  fireEvent.click(screen.getByRole('tab', { name: 'Preview' }))
  expect(screen.getByText('The preview')).toBeInTheDocument()

  fireEvent.click(screen.getByRole('tab', { name: 'Markdown' }))
  expect(screen.queryByText('The preview')).toBeNull()
})

it('renders the preview only while its tab is open in the tabs layout', () => {
  setWide(true)
  localStorage.setItem('forum:reply-layout', 'tabs')
  renderBox()
  expect(screen.queryByText('The preview')).toBeNull()

  fireEvent.click(screen.getByRole('tab', { name: 'Preview' }))
  expect(screen.getByText('The preview')).toBeInTheDocument()
})

it('widens the text with the right arrow and keeps the width for next time', () => {
  setWide(true)
  renderBox()
  const line = screen.getByRole('separator', { name: 'Resize the preview' })

  fireEvent.keyDown(line, { key: 'ArrowRight' })

  expect(line).toHaveAttribute('aria-valuenow', '55')
  expect(localStorage.getItem('forum:reply-write-width')).toBe('55')
})
