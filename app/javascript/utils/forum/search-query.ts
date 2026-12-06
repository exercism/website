// The forum's search text holds words and filters (see "Searching" in
// docs/context/forum.md). The advanced search panel reads and writes the
// filters in that text, so the box and the panel always agree. The server
// reads the whole text (Forum::Thread::ParseSearchQuery), so this file only
// knows the filters that the panel has fields for.

// A word, a quoted phrase, or a filter with a quoted value, as on the server.
const TOKEN = /[^\s"]*"[^"]*(?:"|$)|\S+/g

export type SearchField =
  | 'category'
  | 'track'
  | 'exercise'
  | 'user'
  | 'status'
  | 'in'
  | 'with'
  | 'after'
  | 'before'
  | 'minPosts'
  | 'order'

interface FieldSyntax {
  // The value a token holds for this field, or null if it isn't one.
  read: (token: string) => string | null
  write: (value: string) => string
}

const unquote = (value: string) => value.replace(/^"|"$/g, '')

function keyed(key: string, writeKey = key): FieldSyntax {
  const pattern = new RegExp(`^${key}:(.+)$`, 'i')
  return {
    read: (token) => {
      const match = pattern.exec(token)
      return match ? unquote(match[1]) : null
    },
    write: (value) => `${writeKey}:${value}`,
  }
}

const FIELDS: Record<SearchField, FieldSyntax> = {
  // "#parent:sub" and "category:parent/sub" both name the path "parent/sub".
  category: {
    read: (token) => {
      const hash = /^#([\w:/-]+)$/.exec(token)
      if (hash) {
        return hash[1].replace(':', '/').toLowerCase()
      }
      const keyedValue = keyed('category').read(token)
      return keyedValue ? keyedValue.toLowerCase() : null
    },
    write: (value) => `#${value.replace('/', ':')}`,
  },
  track: keyed('track'),
  exercise: keyed('exercise'),
  user: {
    read: (token) => {
      const at = /^@([\w.-]+)$/.exec(token)
      if (at) {
        return at[1]
      }
      const keyedValue = keyed('user').read(token)
      return keyedValue ? keyedValue.replace(/^@/, '') : null
    },
    write: (value) => `@${value}`,
  },
  status: keyed('status'),
  in: keyed('in'),
  with: keyed('with'),
  after: keyed('after'),
  before: keyed('before'),
  minPosts: keyed('min_posts'),
  order: keyed('order'),
}

export function tokenize(text: string): string[] {
  return text.match(TOKEN) ?? []
}

// The values the text has for a field, such as ['ruby'] for "track:ruby".
export function readField(text: string, field: SearchField): string[] {
  const { read } = FIELDS[field]
  return tokenize(text).flatMap((token) => {
    const value = read(token)
    return value === null ? [] : [value]
  })
}

// The text with the field's tokens replaced by one token for each value. The
// words and the other filters stay as they were.
export function writeField(
  text: string,
  field: SearchField,
  values: string[]
): string {
  const { read, write } = FIELDS[field]
  const kept = tokenize(text).filter((token) => read(token) === null)
  return [...kept, ...values.filter((v) => v !== '').map(write)].join(' ')
}

// Turns one value of a multi-value field on or off, as for the "in" options.
export function toggleValue(
  text: string,
  field: SearchField,
  value: string,
  on: boolean
): string {
  const values = readField(text, field).filter((v) => v !== value)
  return writeField(text, field, on ? [...values, value] : values)
}

// The last word, which the quick search offers to complete.
export function lastWord(text: string): string {
  return /\s$/.test(text) ? '' : text.split(/\s+/).pop() ?? ''
}

// The text with its last word replaced, and a space after it.
export function replaceLastWord(text: string, replacement: string): string {
  const words = text.trimEnd().split(/\s+/).slice(0, -1)
  return [...words, replacement].join(' ') + ' '
}
