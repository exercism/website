import React from 'react'
import { act, render, screen } from '@testing-library/react'
import { MarkdownPreview } from '@/components/forum/composer/MarkdownPreview'
import { previewMarkdown } from '@/utils/forum/api'

jest.mock('@/utils/forum/api', () => ({ previewMarkdown: jest.fn() }))
jest.mock('@/utils/forum/report-error', () => ({ reportError: jest.fn() }))
jest.mock('@/utils/forum/render-preview', () => ({
  renderPreview: (markdown: string) => `<p>browser: ${markdown}</p>`,
}))
jest.mock('@/components/forum/post/MarkdownContent', () => ({
  MarkdownContent: ({ html }: { html: string }) => (
    <div data-testid="content">{html}</div>
  ),
}))

const mockPreview = previewMarkdown as jest.MockedFunction<
  typeof previewMarkdown
>

const rateLimited = { status: 429 }

// Lets the browser's renderer load.
async function settle() {
  await act(async () => {
    await Promise.resolve()
    await Promise.resolve()
  })
}

async function pause() {
  await act(async () => {
    jest.advanceTimersByTime(1000)
    await Promise.resolve()
  })
}

describe('MarkdownPreview', () => {
  beforeEach(() => {
    jest.useFakeTimers()
    jest.clearAllMocks()
  })

  afterEach(() => jest.useRealTimers())

  it('shows the browser’s render at once, before any request', async () => {
    mockPreview.mockResolvedValue('<p>server</p>')
    render(<MarkdownPreview markdown="Hello" />)
    await settle()

    expect(screen.getByTestId('content')).toHaveTextContent(
      '<p>browser: Hello</p>'
    )
    expect(mockPreview).not.toHaveBeenCalled()
  })

  it('swaps in the server’s render after a pause, until the next edit', async () => {
    mockPreview.mockResolvedValue('<p>server: Hello</p>')
    const { rerender } = render(<MarkdownPreview markdown="Hello" />)
    await settle()
    await pause()

    expect(mockPreview).toHaveBeenCalledWith('Hello')
    expect(screen.getByTestId('content')).toHaveTextContent(
      '<p>server: Hello</p>'
    )

    rerender(<MarkdownPreview markdown="Hello there" />)
    expect(screen.getByTestId('content')).toHaveTextContent(
      '<p>browser: Hello there</p>'
    )
  })

  it('keeps the browser’s render when the request fails', async () => {
    mockPreview.mockRejectedValue(rateLimited)
    render(<MarkdownPreview markdown="Hello" />)
    await settle()
    await pause()

    expect(screen.getByTestId('content')).toHaveTextContent(
      '<p>browser: Hello</p>'
    )
    expect(screen.queryByText('Preview unavailable')).not.toBeInTheDocument()
  })

  it('shows the placeholder for empty text', async () => {
    render(<MarkdownPreview markdown="  " />)
    await settle()

    expect(
      screen.getByText('Your post will appear here as you write it.')
    ).toBeInTheDocument()
  })
})
