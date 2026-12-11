import React from 'react'
import { render, screen, fireEvent } from '@testing-library/react'
import '@testing-library/jest-dom'
import { EmojiMenu } from '@/components/forum/composer/EmojiMenu'
import type { EmojiSuggestion } from '@/utils/forum/emoji'

const suggestions: EmojiSuggestion[] = [
  { kind: 'emoji', shortcode: 'rocket', emoji: '🚀' },
  {
    kind: 'track',
    shortcode: 'lang-ruby',
    title: 'Ruby',
    iconUrl: 'https://icons/ruby.svg',
  },
]

test('shows each emoji or track icon with its shortcode, and marks the active one', () => {
  render(
    <EmojiMenu
      suggestions={suggestions}
      activeIndex={1}
      position={{ top: 0, left: 0 }}
      onChoose={jest.fn()}
    />
  )

  expect(screen.getByText(':rocket:')).toBeInTheDocument()
  expect(screen.getByText('🚀')).toBeInTheDocument()
  expect(screen.getByTitle('Ruby')).toHaveAttribute(
    'src',
    'https://icons/ruby.svg'
  )
  const options = screen.getAllByRole('option')
  expect(options[1]).toHaveAttribute('aria-selected', 'true')
})

test('chooses a suggestion with the mouse', () => {
  const onChoose = jest.fn()
  render(
    <EmojiMenu
      suggestions={suggestions}
      activeIndex={0}
      position={{ top: 0, left: 0 }}
      onChoose={onChoose}
    />
  )

  fireEvent.mouseDown(screen.getByText(':lang-ruby:'))

  expect(onChoose).toHaveBeenCalledWith(suggestions[1])
})

test('shows nothing without suggestions', () => {
  const { container } = render(
    <EmojiMenu
      suggestions={[]}
      activeIndex={0}
      position={{ top: 0, left: 0 }}
      onChoose={jest.fn()}
    />
  )

  expect(container).toBeEmptyDOMElement()
})
