import i18n from '@/i18n/i18n'
import { jumpToPost } from './jump-to-post'

// What buildQuote writes above a quote. It is part of the post, so it stays in
// English whatever the reader's language. Older quotes start with an @mention.
const ATTRIBUTION = /^@?([\w-]+) wrote:$/
// How much of a quote has to be in a post for the post to be its source.
const MATCH_LENGTH = 40

/**
 * Turns each "handle wrote:" paragraph and the quote under it into one block,
 * headed by the person's avatar and name. If the quoted post is on the page,
 * clicking the block jumps to it, and a quote of the thread's answer says so.
 * The posts are read from the page, so call this in an effect. It can run again
 * on the same content, to bring the headings up to date.
 */
export function decorateQuotes(root: HTMLElement, classes: QuoteClasses): void {
  root.querySelectorAll('p').forEach((paragraph) => {
    const handle = paragraph.textContent?.trim().match(ATTRIBUTION)?.[1]
    const quote = paragraph.nextElementSibling
    if (!handle || quote?.tagName !== 'BLOCKQUOTE') {
      return
    }
    const block = document.createElement('div')
    block.className = classes.quote
    block.dataset.quoteOf = handle
    paragraph.replaceWith(block)
    block.append(document.createElement('div'), quote)
  })

  root.querySelectorAll<HTMLElement>('[data-quote-of]').forEach((block) => {
    block.firstElementChild?.replaceWith(buildHead(block, root, classes))
  })
}

export type QuoteClasses = Record<
  'quote' | 'quoteHead' | 'quoteAvatar' | 'quoteAnswer' | 'quoteArrow',
  string
>

// Jumps to the quoted post, for a click on a quote. A click on a link inside
// the quote, or one that ends a text selection, is left alone.
export function handleQuoteClick(event: {
  target: EventTarget
  preventDefault: () => void
}): void {
  const target = event.target as Element
  const number =
    target.closest<HTMLElement>('[data-quote-post]')?.dataset.quotePost
  if (
    !number ||
    target.closest('a, [data-copy-code]') ||
    window.getSelection()?.isCollapsed === false
  ) {
    return
  }
  event.preventDefault()
  jumpToPost(Number(number))
}

function buildHead(
  block: HTMLElement,
  root: HTMLElement,
  classes: QuoteClasses
): HTMLElement {
  const handle = block.dataset.quoteOf ?? ''
  const ownPost = root.closest('[data-post-number]')
  const theirPosts = Array.from(
    document.querySelectorAll<HTMLElement>('[data-post-handle]')
  ).filter(
    (post) => post.dataset.postHandle?.toLowerCase() === handle.toLowerCase()
  )
  const passage = withoutSpaces(block.querySelector('blockquote'))
  const source = theirPosts.find(
    (post) =>
      post !== ownPost &&
      passage !== '' &&
      withoutSpaces(post.querySelector('.c-textual-content')).includes(
        passage.slice(0, MATCH_LENGTH)
      )
  )

  // A button, so that the keyboard can jump to the post too.
  const head = document.createElement(source ? 'button' : 'div')
  head.className = classes.quoteHead
  const avatar = theirPosts[0]?.dataset.postAvatar
  if (avatar) {
    const image = document.createElement('img')
    image.src = avatar
    image.alt = ''
    image.className = classes.quoteAvatar
    head.append(image)
  }
  head.append(
    textElement(i18n.t('utils/forum/post-quotes.ts:quoteHead', { handle }))
  )

  if (source) {
    head.setAttribute('type', 'button')
    head.title = i18n.t('utils/forum/post-quotes.ts:goToPost', { handle })
    block.dataset.quotePost = source.dataset.postNumber
    if (source.dataset.postAnswer) {
      head.append(
        textElement(
          i18n.t('utils/forum/post-quotes.ts:resolution'),
          classes.quoteAnswer
        )
      )
    }
    const arrow = textElement('↑', classes.quoteArrow)
    arrow.setAttribute('aria-hidden', 'true')
    head.append(arrow)
  } else {
    delete block.dataset.quotePost
  }
  return head
}

function textElement(text: string, className = ''): HTMLElement {
  const element = document.createElement('span')
  element.textContent = text
  element.className = className
  return element
}

// Selected text and a post's HTML break lines differently, so compare them
// without any spaces.
function withoutSpaces(element: Element | null): string {
  return (element?.textContent ?? '').replace(/\s+/g, '')
}
