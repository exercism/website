import {
  addQuote,
  appendBlock,
  buildQuote,
  swapReplyMention,
  completeMention,
  findMentionQuery,
  prefixLines,
  wrapInDetails,
  wrapSelection,
} from '@/utils/forum/markdown-editing'

describe('wrapSelection', () => {
  it('wraps the selected text and keeps it selected', () => {
    expect(wrapSelection('say hello now', 4, 9, '**')).toEqual({
      text: 'say **hello** now',
      selectionStart: 6,
      selectionEnd: 11,
    })
  })

  it('puts the cursor between the markers when nothing is selected', () => {
    expect(wrapSelection('ab', 1, 1, '`')).toEqual({
      text: 'a``b',
      selectionStart: 2,
      selectionEnd: 2,
    })
  })
})

describe('prefixLines', () => {
  it('prefixes every selected line, from the start of the first one', () => {
    expect(prefixLines('one\ntwo\nthree', 5, 13, '> ').text).toBe(
      'one\n> two\n> three'
    )
  })
})

describe('wrapInDetails', () => {
  it('wraps the selection and selects the summary', () => {
    const result = wrapInDetails('The answer is 42', 14, 16)
    expect(result.text).toBe(
      'The answer is \n<details><summary>Summary</summary>\n\n42\n\n</details>'
    )
    expect(result.text.slice(result.selectionStart, result.selectionEnd)).toBe(
      'Summary'
    )
  })

  it('uses a placeholder when nothing is selected', () => {
    expect(wrapInDetails('', 0, 0)).toEqual({
      text: '<details><summary>Summary</summary>\n\nHidden content\n\n</details>',
      selectionStart: 18,
      selectionEnd: 25,
    })
  })

  it('ends the block with a blank line before any text after it', () => {
    expect(wrapInDetails('a\nb\nc', 2, 3).text).toBe(
      'a\n<details><summary>Summary</summary>\n\nb\n\n</details>\n\nc'
    )
    expect(wrapInDetails('a\n\nb', 0, 1).text).toBe(
      '<details><summary>Summary</summary>\n\na\n\n</details>\n\nb'
    )
  })
})

describe('buildQuote', () => {
  it('quotes each line and names the author', () => {
    expect(buildQuote(' first\nsecond ', 'alice')).toBe(
      '@alice wrote:\n> first\n> second\n\n'
    )
  })
})

describe('appendBlock', () => {
  it('adds the block as its own paragraph', () => {
    expect(appendBlock('Hello  \n', '> quote\n')).toBe('Hello\n\n> quote\n')
    expect(appendBlock('', '> quote\n')).toBe('> quote\n')
  })
})

describe('findMentionQuery', () => {
  it('finds the handle being typed', () => {
    expect(findMentionQuery('hi @ali', 7)).toEqual({ query: 'ali', start: 3 })
    expect(findMentionQuery('@', 1)).toEqual({ query: '', start: 0 })
  })

  it('ignores email addresses and finished mentions', () => {
    expect(findMentionQuery('mail me@example', 15)).toBeNull()
    expect(findMentionQuery('@alice ', 7)).toBeNull()
  })
})

describe('completeMention', () => {
  it('replaces the partial handle and adds a space', () => {
    const text = 'hi @ali there'
    expect(
      completeMention(text, { query: 'ali', start: 3 }, 7, 'alice')
    ).toEqual({
      text: 'hi @alice  there',
      selectionStart: 10,
      selectionEnd: 10,
    })
  })
})

describe('addQuote', () => {
  const quote = '@alice wrote:\n> Thanks\n\n'

  // Replying to alice starts the text with "@alice ", and the quote names her
  // again, so she would be mentioned twice.
  it('replaces a lone reply mention, so the author is mentioned once', () => {
    expect(addQuote('@alice ', quote, 'alice')).toBe(quote)
  })

  it('keeps a mention of someone else', () => {
    expect(addQuote('@bob ', quote, 'alice')).toBe(`@bob\n\n${quote}`)
  })

  it('adds the quote after anything the user has written', () => {
    expect(addQuote('@alice I agree', quote, 'alice')).toBe(
      `@alice I agree\n\n${quote}`
    )
    expect(addQuote('', quote, 'alice')).toBe(quote)
  })
})

describe('swapReplyMention', () => {
  it("moves an untouched mention to the new post's author", () => {
    expect(swapReplyMention('@alice ', 'alice', 'bob')).toBe('@bob ')
    expect(swapReplyMention('', undefined, 'bob')).toBe('@bob ')
    expect(swapReplyMention('@alice ', 'alice', undefined)).toBe('')
  })

  it('keeps anything the user has written', () => {
    expect(swapReplyMention('@alice hi', 'alice', 'bob')).toBe('@alice hi')
  })
})
