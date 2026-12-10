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

async function wait(ms: number) {
  await act(async () => {
    jest.advanceTimersByTime(ms)
    await Promise.resolve()
  })
}

function deferred() {
  let resolve!: (html: string) => void
  const promise = new Promise<string>((r) => (resolve = r))
  return { promise, resolve }
}

const renderAsServer = (markdown: string) =>
  Promise.resolve(`<p>server: ${markdown}</p>`)

describe('MarkdownPreview', () => {
  beforeEach(() => {
    jest.useFakeTimers()
    jest.clearAllMocks()
  })

  afterEach(() => jest.useRealTimers())

  it('renders the text it opens with at once', async () => {
    mockPreview.mockImplementation(renderAsServer)
    render(<MarkdownPreview markdown="Hello" />)
    await wait(0)

    expect(mockPreview).toHaveBeenCalledWith('Hello')
    expect(screen.getByTestId('content')).toHaveTextContent(
      '<p>server: Hello</p>'
    )
  })

  it('renders with the renderMarkdown it is given', async () => {
    const renderMessage = jest.fn(
      async (markdown: string) => `<p>message: ${markdown}</p>`
    )
    render(<MarkdownPreview markdown="Hello" renderMarkdown={renderMessage} />)
    await wait(0)

    expect(renderMessage).toHaveBeenCalledWith('Hello')
    expect(mockPreview).not.toHaveBeenCalled()
    expect(screen.getByTestId('content')).toHaveTextContent(
      '<p>message: Hello</p>'
    )
  })

  it('waits for a 500ms pause in typing before rendering an edit', async () => {
    mockPreview.mockImplementation(renderAsServer)
    const { rerender } = render(<MarkdownPreview markdown="Hello" />)
    await wait(0)

    rerender(<MarkdownPreview markdown="Hello t" />)
    await wait(300)
    rerender(<MarkdownPreview markdown="Hello there" />)
    await wait(499)

    expect(mockPreview).toHaveBeenCalledTimes(1)
    expect(screen.getByTestId('content')).toHaveTextContent(
      '<p>server: Hello</p>'
    )

    await wait(1)
    expect(mockPreview).toHaveBeenCalledTimes(2)
    expect(mockPreview).toHaveBeenLastCalledWith('Hello there')
    expect(screen.getByTestId('content')).toHaveTextContent(
      '<p>server: Hello there</p>'
    )
  })

  it('keeps the last render on screen, and drops an older response that arrives late', async () => {
    const slow = deferred()
    const fast = deferred()
    mockPreview
      .mockResolvedValueOnce('<p>first</p>')
      .mockReturnValueOnce(slow.promise)
      .mockReturnValueOnce(fast.promise)
    const { rerender } = render(<MarkdownPreview markdown="a" />)
    await wait(0)

    rerender(<MarkdownPreview markdown="ab" />)
    await wait(500)
    rerender(<MarkdownPreview markdown="abc" />)
    await wait(500)

    expect(screen.getByTestId('content')).toHaveTextContent('<p>first</p>')

    await act(async () => fast.resolve('<p>abc</p>'))
    await act(async () => slow.resolve('<p>ab</p>'))

    expect(screen.getByTestId('content')).toHaveTextContent('<p>abc</p>')
  })

  it('shows a response to an older request while a newer one is in flight', async () => {
    const older = deferred()
    const newer = deferred()
    mockPreview
      .mockResolvedValueOnce('<p>first</p>')
      .mockReturnValueOnce(older.promise)
      .mockReturnValueOnce(newer.promise)
    const { rerender } = render(<MarkdownPreview markdown="a" />)
    await wait(0)

    rerender(<MarkdownPreview markdown="ab" />)
    await wait(500)
    rerender(<MarkdownPreview markdown="abc" />)
    await wait(500)

    await act(async () => older.resolve('<p>ab</p>'))
    expect(screen.getByTestId('content')).toHaveTextContent('<p>ab</p>')

    await act(async () => newer.resolve('<p>abc</p>'))
    expect(screen.getByTestId('content')).toHaveTextContent('<p>abc</p>')
  })

  it('keeps the last render when a request fails', async () => {
    mockPreview
      .mockResolvedValueOnce('<p>Hello</p>')
      .mockRejectedValueOnce(rateLimited)
    const { rerender } = render(<MarkdownPreview markdown="Hello" />)
    await wait(0)

    rerender(<MarkdownPreview markdown="Hello there" />)
    await wait(500)

    expect(screen.getByTestId('content')).toHaveTextContent('<p>Hello</p>')
    expect(screen.queryByText('Preview unavailable')).not.toBeInTheDocument()
  })

  it('says the preview is unavailable when nothing has rendered', async () => {
    mockPreview.mockRejectedValue(rateLimited)
    render(<MarkdownPreview markdown="Hello" />)
    await wait(0)

    expect(screen.getByText('Preview unavailable')).toBeInTheDocument()
  })

  it('shows the placeholder for empty text, without a request', async () => {
    render(<MarkdownPreview markdown="  " />)
    await wait(500)

    expect(mockPreview).not.toHaveBeenCalled()
    expect(
      screen.getByText('Your post will appear here as you write it.')
    ).toBeInTheDocument()
  })
})
