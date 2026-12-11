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

// The token that stands for one value of a field, such as "#building:website"
// for the category building/website.
export function filterFor(field: SearchField, value: string): string {
  return FIELDS[field].write(value)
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

// Turns one value of a multi-value field on or off, as for "Your threads".
export function toggleValue(
  text: string,
  field: SearchField,
  value: string,
  on: boolean
): string {
  const values = readField(text, field).filter((v) => v !== value)
  return writeField(text, field, on ? [...values, value] : values)
}

// What the server reads as a filter (Forum::Thread::ParseSearchQuery). Any other
// word with a colon in it is a word to look for.
const HANDLES = '@?[\\w.-]+(,@?[\\w.-]+)*'
const SLUGS = '[\\w+#.-]+(,[\\w+#.-]+)*'
const PATHS = '[a-z0-9-]+([/:][a-z0-9-]+)?(,[a-z0-9-]+([/:][a-z0-9-]+)?)*'
const DATE = '(\\d{1,4}|\\d{4}-\\d{2}(-\\d{2})?)'
const FILTER = new RegExp(
  `^(${[
    '@[\\w.-]+',
    `#${PATHS}`,
    `(users?|started|created):${HANDLES}`,
    `(category|categories):${PATHS}`,
    `(tracks?|exercises?|locales?):${SLUGS}`,
    'status:(open|locked|resolved|unresolved|noreplies|solved|unsolved|answered)',
    'in:(title|first|replies|likes|posted|started|watching|unseen|pinned)',
    'with:images',
    'order:(latest|oldest|likes|views|relevance)',
    `(after|before):${DATE}`,
    '(min|max)_(posts|views):\\d{1,9}',
  ].join('|')})$`,
  'i'
)

// As on the server, only a filter's value can be quoted, as in user:"alice". A
// token that starts with a quote, such as "@alice", is a phrase.
const KEYED = /^([a-z_]+):(.+)$/i
const DATED = /^(?:after|before):(.+)$/i

function isFilter(token: string): boolean {
  const keyed = KEYED.exec(token)
  const unquoted = keyed
    ? `${keyed[1]}:${keyed[2].replace(/^"|"$/g, '').trim()}`
    : token
  if (!FILTER.test(unquoted)) {
    return false
  }
  const date = DATED.exec(unquoted)
  return date === null || isDate(date[1])
}

// A year, a month or a day that exists, or a number of days ago, as
// read_date reads it on the server. after:2026-13 and before:2026-02-31 are
// words.
function isDate(value: string): boolean {
  const parts = /^(\d{4})-(\d{2})(?:-(\d{2}))?$/.exec(value)
  if (!parts) {
    return true
  }
  const [year, month, day] = parts.slice(1).map(Number)
  if (month < 1 || month > 12) {
    return false
  }
  return parts[3] === undefined || (day >= 1 && day <= daysIn(year, month))
}

function daysIn(year: number, month: number): number {
  if (month === 2) {
    const isLeap = (year % 4 === 0 && year % 100 !== 0) || year % 400 === 0
    return isLeap ? 29 : 28
  }
  return [4, 6, 9, 11].includes(month) ? 30 : 31
}

const TOKEN_AND_SPACE = new RegExp(`(${TOKEN.source})(\\s*)`, 'g')

// Takes the filters out of the text. The word being typed, with no space after
// it, is left until it is finished, unless `isFinished`.
export function takeFilters(
  text: string,
  isFinished = false
): { filters: string[]; text: string } {
  const filters: string[] = []
  const rest = text.replace(
    TOKEN_AND_SPACE,
    (whole, token: string, space: string) => {
      if ((space === '' && !isFinished) || !isFilter(token)) {
        return whole
      }
      filters.push(token)
      return ''
    }
  )
  return { filters, text: filters.length > 0 ? rest.trimStart() : text }
}
