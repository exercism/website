import {
  lastWord,
  readField,
  replaceLastWord,
  toggleValue,
  tokenize,
  writeField,
} from '@/utils/forum/search-query'

describe('search-query', () => {
  it('splits the text into words, phrases and filters', () => {
    expect(tokenize('borrow "a phrase" user:"bob smith" -x')).toEqual([
      'borrow',
      '"a phrase"',
      'user:"bob smith"',
      '-x',
    ])
  })

  it('reads the values of a field', () => {
    expect(readField('mutex track:ruby track:go', 'track')).toEqual([
      'ruby',
      'go',
    ])
    expect(readField('#building:website', 'category')).toEqual([
      'building/website',
    ])
    expect(readField('category:Building/Website', 'category')).toEqual([
      'building/website',
    ])
    expect(readField('@alice user:@bob', 'user')).toEqual(['alice', 'bob'])
    expect(readField('in:title in:first', 'in')).toEqual(['title', 'first'])
    expect(readField('min_posts:3', 'minPosts')).toEqual(['3'])
    expect(readField('mutex', 'track')).toEqual([])
  })

  it('does not take a phrase that mentions a filter for a filter', () => {
    expect(readField('"track:ruby is neat"', 'track')).toEqual([])
  })

  it('replaces a field, leaving the words and other filters alone', () => {
    expect(writeField('mutex track:ruby status:open', 'track', ['go'])).toBe(
      'mutex status:open track:go'
    )
    expect(writeField('mutex track:ruby', 'track', [])).toBe('mutex')
    expect(writeField('', 'category', ['building/website'])).toBe(
      '#building:website'
    )
    expect(writeField('mutex', 'user', ['alice', 'bob'])).toBe(
      'mutex @alice @bob'
    )
    expect(writeField('mutex @alice', 'user', [''])).toBe('mutex')
  })

  it('turns one value of a field on and off', () => {
    const on = toggleValue('mutex', 'in', 'title', true)
    expect(on).toBe('mutex in:title')
    expect(toggleValue(on, 'in', 'first', true)).toBe('mutex in:title in:first')
    expect(toggleValue('mutex in:title in:first', 'in', 'title', false)).toBe(
      'mutex in:first'
    )
  })

  it('finds and replaces the last word', () => {
    expect(lastWord('borrow #rub')).toBe('#rub')
    expect(lastWord('borrow ')).toBe('')
    expect(lastWord('')).toBe('')
    expect(replaceLastWord('borrow #rub', '#ruby')).toBe('borrow #ruby ')
    expect(replaceLastWord('@al', '@alice')).toBe('@alice ')
  })
})
