import {
  addQuote,
  buildQuote,
  swapReplyMention,
  completeMention,
  findMentionQuery,
  findDetailsBlock,
  hasUploadPlaceholder,
  findSpoiler,
  insertCodeBlock,
  isLargePaste,
  toggleDetails,
  toggleLink,
  togglePrefix,
  toggleSpoiler,
  toggleWrap,
  unwrap,
  uploadPlaceholder,
  wrapInCodeBlock,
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

  // "|" marks the cursor, before and after.
  const quoteAt = (marked: string) => {
    const [before, after] = marked.split('|')
    const result = addQuote(before + after, quote, 'alice', before.length)
    expect(result.selectionStart).toBe(result.selectionEnd)
    return `${result.text.slice(0, result.selectionEnd)}|${result.text.slice(
      result.selectionEnd
    )}`
  }

  // Replying to alice starts the text with "@alice ", and the quote names her
  // again, so she would be mentioned twice.
  it('replaces a lone reply mention, so the author is mentioned once', () => {
    expect(quoteAt('@alice |')).toBe(`${quote}|`)
    expect(quoteAt('|@alice ')).toBe(`${quote}|`)
  })

  it('keeps a mention of someone else', () => {
    expect(quoteAt('@bob |')).toBe(`@bob\n\n${quote}|`)
  })

  it('goes at the end when there is no cursor', () => {
    expect(addQuote('@alice I agree  \n', quote, 'alice').text).toBe(
      `@alice I agree\n\n${quote}`
    )
    expect(addQuote('', quote, 'alice').text).toBe(quote)
  })

  it('goes at the cursor, as its own paragraph', () => {
    expect(quoteAt('One|\n\nTwo')).toBe(`One\n\n${quote}|\n\nTwo`)
    expect(quoteAt('One\n\n|\n\nTwo')).toBe(`One\n\n${quote}|\n\nTwo`)
    expect(quoteAt('One\n|Two')).toBe(`One\n\n${quote}|\n\nTwo`)
    expect(quoteAt('|One')).toBe(`${quote}|\n\nOne`)
    expect(quoteAt('One|Two')).toBe(`One\n\n${quote}|\n\nTwo`)
  })

  it('adds no empty lines when only spaces follow', () => {
    expect(quoteAt('One|\n \n')).toBe(`One\n\n${quote}|`)
  })

  it('adds no more empty lines for a second quote', () => {
    expect(quoteAt(quoteAt('One|\n\nTwo'))).toBe(
      `One\n\n${quote}${quote}|\n\nTwo`
    )
  })

  it("keeps the next line's indent", () => {
    expect(quoteAt('One|\n\n    code')).toBe(`One\n\n${quote}|\n\n    code`)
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

describe('toggleWrap', () => {
  it('wraps a selection that has no markers', () => {
    expect(toggleWrap('say hello', 4, 9, '**')).toEqual({
      text: 'say **hello**',
      selectionStart: 6,
      selectionEnd: 11,
    })
  })

  it('unwraps when the markers sit just outside the selection', () => {
    // Bold, then Bold again, gives back the plain text.
    const once = toggleWrap('say hello', 4, 9, '**')
    expect(
      toggleWrap(once.text, once.selectionStart, once.selectionEnd, '**')
    ).toEqual({ text: 'say hello', selectionStart: 4, selectionEnd: 9 })
  })

  it('unwraps when the selection includes the markers', () => {
    expect(toggleWrap('say _hello_', 4, 11, '_')).toEqual({
      text: 'say hello',
      selectionStart: 4,
      selectionEnd: 9,
    })
  })

  it('removes an empty pair around the cursor', () => {
    expect(toggleWrap('a****b', 3, 3, '**')).toEqual({
      text: 'ab',
      selectionStart: 1,
      selectionEnd: 1,
    })
  })

  it('wraps bold text in italics, as italics is a different marker', () => {
    expect(toggleWrap('**hi**', 0, 6, '_').text).toBe('_**hi**_')
  })
})

describe('toggleLink', () => {
  it('links the selection and selects the URL to type over', () => {
    expect(toggleLink('see docs', 4, 8)).toEqual({
      text: 'see [docs](https://)',
      selectionStart: 11,
      selectionEnd: 19,
    })
  })

  it('unlinks a selection inside a link', () => {
    expect(toggleLink('see [docs](https://x.org) now', 5, 9)).toEqual({
      text: 'see docs now',
      selectionStart: 4,
      selectionEnd: 8,
    })
  })
})

describe('togglePrefix', () => {
  it('adds the prefix to each line, and keeps the cursor in its text', () => {
    expect(togglePrefix('one\ntwo', 5, 5, '> ')).toEqual({
      text: 'one\n> two',
      selectionStart: 7,
      selectionEnd: 7,
    })
  })

  it('removes it when every selected line has it', () => {
    expect(togglePrefix('- a\n- b', 0, 7, '- ')).toEqual({
      text: 'a\nb',
      selectionStart: 0,
      selectionEnd: 3,
    })
  })

  it('adds it to the lines that lack it when only some have it', () => {
    expect(togglePrefix('- a\nb', 0, 5, '- ').text).toBe('- a\n- b')
  })
})

describe('unwrap', () => {
  it('keeps the text between the markers, and the selection on it', () => {
    // "**bold**" with the cursor after the "o".
    expect(
      unwrap('a **bold** b', { from: 2, to: 10 }, { from: 4, to: 8 }, 6, 6)
    ).toEqual({ text: 'a bold b', selectionStart: 4, selectionEnd: 4 })
  })

  it('selects the kept text when the selection was on a part that went', () => {
    // A link with its URL selected, as Link leaves it.
    const text = 'see [docs](https://) now'
    expect(
      unwrap(text, { from: 4, to: 20 }, { from: 5, to: 9 }, 11, 19)
    ).toEqual({ text: 'see docs now', selectionStart: 4, selectionEnd: 8 })
  })
})

describe('findDetailsBlock', () => {
  const block =
    'Intro\n\n<details><summary>Spoiler</summary>\n\nThe answer\n\n</details>\n\nAfter'

  it('finds the block around the cursor, with its summary and body', () => {
    expect(findDetailsBlock(block, 40, 40)).toEqual({
      start: 7,
      end: 66,
      summary: 'Spoiler',
      body: 'The answer',
    })
  })

  it('finds nothing outside a block', () => {
    expect(findDetailsBlock(block, 2, 2)).toBeNull()
    expect(findDetailsBlock(block, block.length, block.length)).toBeNull()
  })

  it('finds the innermost of nested blocks', () => {
    const nested =
      '<details><summary>Out</summary>\n\n<details><summary>In</summary>\n\nx\n\n</details>\n\n</details>'
    expect(
      findDetailsBlock(nested, nested.indexOf('x'), nested.indexOf('x'))
        ?.summary
    ).toBe('In')
  })
})

describe('toggleDetails', () => {
  it('turns off again, giving back the text it started with', () => {
    // Details on "Hello", then Details again with "Summary" selected.
    const on = toggleDetails('Hello', 0, 5)
    expect(on.text).toBe(
      '<details><summary>Summary</summary>\n\nHello\n\n</details>'
    )
    expect(toggleDetails(on.text, on.selectionStart, on.selectionEnd)).toEqual({
      text: 'Hello',
      selectionStart: 0,
      selectionEnd: 5,
    })
  })

  it('keeps a summary the author wrote, as a paragraph', () => {
    const text =
      'A\n\n<details><summary>Why?</summary>\n\nBecause\n\n</details>\n\nB'
    expect(toggleDetails(text, 30, 30).text).toBe('A\n\nWhy?\n\nBecause\n\nB')
  })

  it('removes an untouched block entirely', () => {
    const on = toggleDetails('', 0, 0)
    expect(
      toggleDetails(on.text, on.selectionStart, on.selectionEnd).text
    ).toBe('')
  })
})

describe('wrapInCodeBlock', () => {
  it('adds no blank lines when the selection is whole lines', () => {
    expect(wrapInCodeBlock('x = 1', 0, 5).text).toBe('```\nx = 1\n```')
  })

  it('puts the fences on their own lines inside a line', () => {
    expect(wrapInCodeBlock('run x now', 4, 5).text).toBe(
      'run \n```\nx\n```\n now'
    )
  })
})

describe('inline formats and the spaces around a selection', () => {
  it('leaves a trailing space outside the bold markers', () => {
    // A double-click or drag often takes in the space after the word.
    expect(toggleWrap('moved into Exercism itself', 0, 20, '**')).toEqual({
      text: '**moved into Exercism** itself',
      selectionStart: 2,
      selectionEnd: 21,
    })
  })

  it('leaves a leading space outside too', () => {
    expect(toggleWrap('say hello', 3, 9, '_').text).toBe('say _hello_')
  })

  it('wraps a selection of only spaces as it is', () => {
    expect(toggleWrap('a  b', 1, 3, '`').text).toBe('a`  `b')
  })

  it('leaves the spaces outside a link too', () => {
    expect(toggleLink('see docs now', 3, 9).text).toBe(
      'see [docs](https://) now'
    )
  })
})

describe('hasUploadPlaceholder', () => {
  it('finds an image that is still uploading', () => {
    expect(
      hasUploadPlaceholder(
        `Look:\n${uploadPlaceholder('a1b2c3', 'my [cat].png')}\n`
      )
    ).toBe(true)
    expect(hasUploadPlaceholder('![Uploading cat.png](/cat.png)')).toBe(false)
  })
})

describe('toggleSpoiler', () => {
  it('wraps a selection within a line inline, leaving spaces outside', () => {
    expect(toggleSpoiler('it is 42 ok', 6, 9)).toEqual({
      text: 'it is [spoiler]42[/spoiler] ok',
      selectionStart: 15,
      selectionEnd: 17,
    })
  })

  it('inserts empty markers with the cursor between them', () => {
    expect(toggleSpoiler('', 0, 0)).toEqual({
      text: '[spoiler][/spoiler]',
      selectionStart: 9,
      selectionEnd: 9,
    })
  })

  it('puts the markers on their own lines around whole lines', () => {
    const text = 'Intro\n```\ncode\n```\nEnd'
    expect(toggleSpoiler(text, 7, 16)).toEqual({
      text: 'Intro\n[spoiler]\n```\ncode\n```\n[/spoiler]\nEnd',
      selectionStart: 16,
      selectionEnd: 28,
    })
  })

  it('gives back the text it started with when clicked twice', () => {
    for (const [text, start, end] of [
      ['it is 42 ok', 6, 8],
      ['', 0, 0],
      ['Intro\n```\ncode\n```\nEnd', 7, 16],
    ] as const) {
      const on = toggleSpoiler(text, start, end)
      const off = toggleSpoiler(on.text, on.selectionStart, on.selectionEnd)
      expect(off.text).toBe(text)
    }
  })

  it('turns off from anywhere inside, keeping the cursor on the same text', () => {
    expect(toggleSpoiler('a [spoiler]secret[/spoiler] b', 14, 14)).toEqual({
      text: 'a secret b',
      selectionStart: 5,
      selectionEnd: 5,
    })
  })
})

describe('findSpoiler', () => {
  it('finds the innermost spoiler around the cursor, in any case', () => {
    const text = '[SPOILER]a [spoiler]b[/spoiler] c[/Spoiler]'
    expect(findSpoiler(text, 20, 20)).toEqual({
      start: 11,
      end: 31,
      innerStart: 20,
      innerEnd: 21,
    })
    expect(findSpoiler(text, 33, 33)?.start).toBe(0)
  })

  it('finds nothing outside a spoiler or for an unclosed one', () => {
    expect(findSpoiler('x [spoiler]y[/spoiler]', 1, 1)).toBeNull()
    expect(findSpoiler('[spoiler] y', 10, 10)).toBeNull()
  })
})

describe('isLargePaste', () => {
  it('counts ten lines or more as large, ignoring line breaks at the end', () => {
    const lines = (n: number) => Array.from({ length: n }, () => 'x').join('\n')
    expect(isLargePaste(lines(9))).toBe(false)
    expect(isLargePaste(`${lines(9)}\n\n`)).toBe(false)
    expect(isLargePaste(lines(10))).toBe(true)
    expect(isLargePaste(lines(10).replace(/\n/g, '\r\n'))).toBe(true)
  })
})

describe('insertCodeBlock', () => {
  it('puts the paste in a code block on lines of its own', () => {
    expect(
      insertCodeBlock('Look at this: and that', 14, 14, 'a = "b"\n', {
        spoiler: false,
      })
    ).toEqual({
      text: 'Look at this: \n```\na = "b"\n```\nand that',
      selectionStart: 31,
      selectionEnd: 31,
    })
  })

  it('puts the cursor on the line after the block', () => {
    expect(insertCodeBlock('x\n', 2, 2, 'y', { spoiler: false })).toEqual({
      text: 'x\n```\ny\n```\n',
      selectionStart: 12,
      selectionEnd: 12,
    })
    expect(insertCodeBlock('\nz', 0, 0, 'y', { spoiler: false })).toEqual({
      text: '```\ny\n```\nz',
      selectionStart: 10,
      selectionEnd: 10,
    })
  })

  it('can put the code block in a spoiler', () => {
    expect(insertCodeBlock('', 0, 0, 'y', { spoiler: true }).text).toBe(
      '[spoiler]\n```\ny\n```\n[/spoiler]\n'
    )
  })

  it('uses a longer fence than any in the paste, and keeps the text as it was', () => {
    const pasted = 'Say "hi" and it\'s fine:\r\n````js\nx\n````'
    expect(insertCodeBlock('', 0, 0, pasted, { spoiler: false }).text).toBe(
      '`````\nSay "hi" and it\'s fine:\n````js\nx\n````\n`````\n'
    )
  })
})
