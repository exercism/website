// Markdown::ReplaceShortcodes reads the same file, so the composer offers
// exactly the shortcodes that posts show as emoji.
import emojiData from '../../../../config/emoji.json'
import type { ForumTrack } from '@/components/forum/types'

const EMOJI: Record<string, string> = emojiData.emoji
const NAMES = Object.keys(EMOJI)

export const MAX_SUGGESTIONS = 8

export type EmojiSuggestion =
  | { kind: 'emoji'; shortcode: string; emoji: string }
  | { kind: 'track'; shortcode: string; title: string; iconUrl: string }

export interface EmojiQuery {
  // What follows the ":", such as "ro".
  query: string
  // Where the ":" sits in the text.
  start: number
}

// Finds the ":name" being typed just before the cursor, once it has two
// characters. The ":" must start the text or follow whitespace or an opening
// bracket, as the renderer only turns those into emoji, so "Foo::Bar" and
// "12:30" don't open the menu.
export function findEmojiQuery(
  text: string,
  cursor: number
): EmojiQuery | null {
  const match = /(^|[\s(]):([a-z0-9_+-]{2,})$/i.exec(text.slice(0, cursor))
  if (!match) {
    return null
  }
  return {
    query: match[2].toLowerCase(),
    start: cursor - match[2].length - 1,
  }
}

// The emoji and tracks that match the query. Names that start with it come
// first, then tracks, then names with a later word that starts with it. Up to
// six emoji go before the tracks, so ":ru" still offers Ruby's icon. A query
// that starts with "lang", such as "lang-ru", offers only tracks.
export function emojiSuggestions(
  query: string,
  tracks: ForumTrack[]
): EmojiSuggestion[] {
  const onlyTracks = query.startsWith('lang')
  const slugStart = onlyTracks ? query.replace(/^lang-?/, '') : query
  const tracksFound = tracks
    .filter(({ slug }) => slug.startsWith(slugStart))
    .map(
      ({ slug, title, iconUrl }): EmojiSuggestion => ({
        kind: 'track',
        shortcode: `lang-${slug}`,
        title,
        iconUrl,
      })
    )
  if (onlyTracks) {
    return tracksFound.slice(0, MAX_SUGGESTIONS)
  }
  // An exact match goes first, so ":smile" offers 😄 before 😃 smiley.
  const starting = NAMES.filter((name) => name.startsWith(query)).sort(
    (a, b) => Number(b === query) - Number(a === query)
  )
  const inWords = NAMES.filter(
    (name) => !name.startsWith(query) && name.includes(`_${query}`)
  )
  return [
    ...starting.slice(0, 6).map(emojiSuggestion),
    ...tracksFound,
    ...[...starting.slice(6), ...inWords].map(emojiSuggestion),
  ].slice(0, MAX_SUGGESTIONS)
}

function emojiSuggestion(name: string): EmojiSuggestion {
  return { kind: 'emoji', shortcode: name, emoji: EMOJI[name] }
}

// The text that replaces ":partial": the whole shortcode and a space, which
// the renderer turns into the emoji, as a chosen @mention is its handle.
export function shortcodeInsert(suggestion: EmojiSuggestion): string {
  return `:${suggestion.shortcode}: `
}
