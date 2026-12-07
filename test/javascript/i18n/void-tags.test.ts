import en from '@/i18n/en'

// react-i18next parses strings with html-parse-stringify, which treats a tag
// named after an HTML void element as empty, so its text renders outside it.
const VOID_ELEMENTS = [
  'area',
  'base',
  'br',
  'col',
  'embed',
  'hr',
  'img',
  'input',
  'link',
  'meta',
  'param',
  'source',
  'track',
  'wbr',
]
const VOID_TAG = new RegExp(`<(${VOID_ELEMENTS.join('|')})\\s*>`, 'i')

function collectStrings(value: unknown, path: string): [string, string][] {
  if (typeof value === 'string') return [[path, value]]
  if (value && typeof value === 'object') {
    return Object.entries(value).flatMap(([key, child]) =>
      collectStrings(child, `${path}.${key}`)
    )
  }
  return []
}

test('no English string uses an HTML void element as a tag name', () => {
  const offending = collectStrings(en, 'en')
    .filter(([, text]) => VOID_TAG.test(text))
    .map(([path]) => path)

  expect(offending).toEqual([])
})
