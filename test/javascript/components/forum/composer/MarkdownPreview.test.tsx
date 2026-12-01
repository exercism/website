import React from 'react'
import { act, render, screen } from '@testing-library/react'
import { MarkdownPreview } from '@/components/forum/composer/MarkdownPreview'
import { previewMarkdown } from '@/utils/forum/api'

jest.mock('@/utils/forum/api', () => ({ previewMarkdown: jest.fn() }))
jest.mock('@/utils/forum/report-error', () => ({ reportError: jest.fn() }))
jest.mock('@/components/forum/post/MarkdownContent', () => ({
  MarkdownContent: ({ html }: { html: string }) => (
    <div data-testid="content">{html}</div>
  ),
}))

const mockPreview = previewMarkdown as jest.MockedFunction<
  typeof previewMarkdown
>

const rateLimited = { status: 429 }

async function waitForPreview() {
  await act(async () => {
    jest.advanceTimersByTime(1200)
    await Promise.resolve()
  })
}

describe('MarkdownPreview', () => {
  beforeEach(() => {
    jest.useFakeTimers()
    jest.clearAllMocks()
  })

  afterEach(() => jest.useRealTimers())

  it('says the preview is unavailable when the first request fails', async () => {
    mockPreview.mockRejectedValue(rateLimited)

    render(<MarkdownPreview markdown="Hello" />)
    await waitForPreview()

    expect(screen.getByText('Preview unavailable')).toBeInTheDocument()
    expect(
      screen.queryByText('Your post will appear here as you write it.')
    ).not.toBeInTheDocument()
  })

  it('keeps the last good preview and tries again on the next edit', async () => {
    mockPreview.mockResolvedValueOnce('<p>Hello</p>')
    const { rerender } = render(<MarkdownPreview markdown="Hello" />)
    await waitForPreview()

    mockPreview.mockRejectedValueOnce(rateLimited)
    rerender(<MarkdownPreview markdown="Hello there" />)
    await waitForPreview()

    expect(screen.getByText('Preview unavailable')).toBeInTheDocument()
    expect(screen.getByTestId('content')).toHaveTextContent('<p>Hello</p>')

    mockPreview.mockResolvedValueOnce('<p>Hello there!</p>')
    rerender(<MarkdownPreview markdown="Hello there!" />)
    await waitForPreview()

    expect(screen.queryByText('Preview unavailable')).not.toBeInTheDocument()
    expect(screen.getByTestId('content')).toHaveTextContent(
      '<p>Hello there!</p>'
    )
  })
})
