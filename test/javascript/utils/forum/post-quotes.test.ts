/* eslint-disable testing-library/no-node-access -- decorateQuotes works on plain DOM nodes. */
import {
  decorateQuotes,
  handleQuoteClick,
  type QuoteClasses,
} from '@/utils/forum/post-quotes'
import { jumpToPost } from '@/utils/forum/jump-to-post'

jest.mock('@/utils/forum/jump-to-post', () => ({ jumpToPost: jest.fn() }))

const classes: QuoteClasses = {
  quote: 'quote',
  quoteHead: 'head',
  quoteAvatar: 'avatar',
  quoteAnswer: 'answer',
  quoteArrow: 'arrow',
}

function buildThread(quoted: string): HTMLElement {
  document.body.innerHTML = `
    <article data-post-number="2" data-post-handle="Maria" data-post-avatar="/maria.png">
      <div class="c-textual-content"><p>Use a <code>Hash</code>
        for this.</p></div>
    </article>
    <article data-post-number="3" data-post-handle="kenji">
      <div class="c-textual-content" id="reply"><p><strong class="mention">@Maria</strong> wrote:</p>
        <blockquote><p>${quoted}</p></blockquote><p>Thanks!</p></div>
    </article>`
  return document.getElementById('reply') as HTMLElement
}

describe('decorateQuotes', () => {
  beforeEach(() => jest.clearAllMocks())

  it('links a quote to the post it came from', () => {
    const reply = buildThread('a Hash for this')
    decorateQuotes(reply, classes)

    const quote = reply.querySelector('.quote') as HTMLElement
    expect(quote).toHaveTextContent(/^Maria:↑\s*a Hash for this$/)
    expect(quote.querySelector('img')).toHaveAttribute('src', '/maria.png')

    handleQuoteClick({
      target: quote.querySelector('blockquote') as Element,
      preventDefault: jest.fn(),
    })
    expect(jumpToPost).toHaveBeenCalledWith(2)
  })

  it('links to nothing when no post has the words', () => {
    const reply = buildThread('something else')
    decorateQuotes(reply, classes)

    expect(reply.querySelector('.quote')).toHaveTextContent('Maria:')
    expect(reply.querySelector('button')).toBeNull()
  })

  it('marks a quote of the answer when it runs again', () => {
    const reply = buildThread('a Hash for this')
    decorateQuotes(reply, classes)
    expect(reply).not.toHaveTextContent('Resolution')

    const source = document.querySelector<HTMLElement>('[data-post-number="2"]')
    source!.dataset.postAnswer = 'true'
    decorateQuotes(reply, classes)

    expect(reply).toHaveTextContent('Resolution')
    expect(reply.querySelectorAll('.quote')).toHaveLength(1)
    expect(reply.querySelectorAll('.head')).toHaveLength(1)
  })
})
