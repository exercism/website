import {
  filterFor,
  readField,
  takeFilters,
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

  it('takes the finished filters out of the text', () => {
    expect(takeFilters('borrow @iHiD track:ru')).toEqual({
      filters: ['@iHiD'],
      text: 'borrow track:ru',
    })
    expect(takeFilters('#support:account status:later ', true)).toEqual({
      filters: ['#support:account'],
      text: 'status:later ',
    })
    expect(takeFilters('"two words ')).toEqual({
      filters: [],
      text: '"two words ',
    })
  })

  it('takes only a quoted value for a filter, as the server does', () => {
    expect(takeFilters('"@alice" "status:open" user:"bob" ', true)).toEqual({
      filters: ['user:"bob"'],
      text: '"@alice" "status:open" ',
    })
  })

  it('leaves dates that do not exist in the text, as the server does', () => {
    expect(
      takeFilters('after:2026-13 before:2026-02-31 after:2026-00 ', true)
    ).toEqual({
      filters: [],
      text: 'after:2026-13 before:2026-02-31 after:2026-00 ',
    })
    expect(
      takeFilters(
        'after:2026 after:2026-12 before:2028-02-29 after:7 before:"2026-04-30" ',
        true
      ).filters
    ).toEqual([
      'after:2026',
      'after:2026-12',
      'before:2028-02-29',
      'after:7',
      'before:"2026-04-30"',
    ])
    expect(takeFilters('before:2026-02-29 ', true).filters).toEqual([])
  })

  it('writes the token for one value of a field', () => {
    expect(filterFor('category', 'building/website')).toBe('#building:website')
  })
})
