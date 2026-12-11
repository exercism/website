import {
  emojiSuggestions,
  findEmojiQuery,
  shortcodeInsert,
  MAX_SUGGESTIONS,
} from '@/utils/forum/emoji'
import type { ForumTrack } from '@/components/forum/types'

const tracks: ForumTrack[] = [
  { slug: 'ruby', title: 'Ruby', iconUrl: 'https://icons/ruby.svg' },
  { slug: 'rust', title: 'Rust', iconUrl: 'https://icons/rust.svg' },
  { slug: 'go', title: 'Go', iconUrl: 'https://icons/go.svg' },
]

describe('findEmojiQuery', () => {
  test('finds a shortcode once it has two characters', () => {
    expect(findEmojiQuery('Ship it :r', 10)).toBeNull()
    expect(findEmojiQuery('Ship it :ro', 11)).toEqual({ query: 'ro', start: 8 })
    expect(findEmojiQuery(':+1', 3)).toEqual({ query: '+1', start: 0 })
    expect(findEmojiQuery('(:lang-ru', 9)).toEqual({
      query: 'lang-ru',
      start: 1,
    })
  })

  test('ignores colons inside other text', () => {
    expect(findEmojiQuery('Foo::Ba', 7)).toBeNull()
    expect(findEmojiQuery('at 12:30', 8)).toBeNull()
    expect(findEmojiQuery('see https://ex', 14)).toBeNull()
    expect(findEmojiQuery(':rocket: done', 13)).toBeNull()
  })
})

describe('emojiSuggestions', () => {
  test('offers emoji whose names start with the query first', () => {
    const found = emojiSuggestions('rocke', tracks)
    expect(found[0]).toEqual({
      kind: 'emoji',
      shortcode: 'rocket',
      emoji: '🚀',
    })
  })

  test('offers an exact match first, then emoji with a later word that starts with the query', () => {
    const shortcodes = emojiSuggestions('smile', []).map((s) => s.shortcode)
    expect(shortcodes[0]).toBe('smile')
    expect(shortcodes).toContain('sweat_smile')
  })

  test('offers tracks by their slug', () => {
    const found = emojiSuggestions('ru', tracks)
    expect(found).toContainEqual({
      kind: 'track',
      shortcode: 'lang-ruby',
      title: 'Ruby',
      iconUrl: 'https://icons/ruby.svg',
    })
    expect(found.length).toBeLessThanOrEqual(MAX_SUGGESTIONS)
  })

  test('offers only tracks for a query that starts with lang', () => {
    expect(emojiSuggestions('lang-ru', tracks).map((s) => s.shortcode)).toEqual(
      ['lang-ruby', 'lang-rust']
    )
    expect(emojiSuggestions('lang', tracks)).toHaveLength(3)
  })

  test('knows the names Discourse used', () => {
    expect(emojiSuggestions('slight_smile', [])[0]).toMatchObject({
      emoji: '🙂',
    })
  })
})

test('shortcodeInsert writes the whole shortcode and a space', () => {
  expect(
    shortcodeInsert({ kind: 'emoji', shortcode: 'rocket', emoji: '🚀' })
  ).toBe(':rocket: ')
})
