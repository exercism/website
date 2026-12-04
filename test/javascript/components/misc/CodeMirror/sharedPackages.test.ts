import { readFileSync } from 'fs'
import { join } from 'path'

const lockfile = readFileSync(
  join(__dirname, '../../../../../pnpm-lock.yaml'),
  'utf8'
)

// pnpm-lock.yaml can hold two YAML documents, and the project's own sections
// are in the last one.
function section(name: string): string {
  const start = lockfile.lastIndexOf(`\n${name}:\n`)
  if (start === -1) return ''
  const end = lockfile.slice(start + 1).search(/\n\S/)
  return end === -1
    ? lockfile.slice(start)
    : lockfile.slice(start, start + 1 + end)
}

function escape(text: string): string {
  return text.replace(/[.*+?^${}()|[\]\\/]/g, '\\$&')
}

// The versions of a package that pnpm installs.
function versionsOf(name: string): string[] {
  const pattern = new RegExp(`^  '?${escape(name)}@([^':(]+)'?:`, 'gm')
  return [...section('packages').matchAll(pattern)].map((match) => match[1])
}

// What an override in pnpm-workspace.yaml replaces a package with, as
// `name@version`, when it points at another package (`npm:name@version`).
function overrideOf(name: string): string | undefined {
  const pattern = new RegExp(`^  '?${escape(name)}'?: npm:(\\S+)$`, 'm')
  return section('overrides').match(pattern)?.[1]
}

// With two copies of @lezer/highlight a language silently loses its
// highlighting, and with two copies of state or view an extension is ignored.
// pnpm adds a second copy when a range in package.json, or one a grammar asks
// for, doesn't include the version that is already installed. To fix it, raise
// the range in package.json to a version that satisfies them all and run
// `pnpm dedupe`.
test.each([
  '@codemirror/autocomplete',
  '@codemirror/commands',
  '@codemirror/language',
  '@codemirror/lint',
  '@codemirror/search',
  '@codemirror/state',
  '@codemirror/view',
  '@lezer/common',
  '@lezer/highlight',
  '@lezer/lr',
])('pnpm installs one copy of %s', (name) => {
  const override = overrideOf(name)
  const installed = override
    ? versionsOf(override.slice(0, override.lastIndexOf('@')))
    : versionsOf(name)

  expect(installed).toHaveLength(1)
})

// Once pnpm-workspace.yaml overrides @lezer/lr with Exercism's fork, every
// grammar has to get the fork. If one kept the original @lezer/lr, it would be
// parsed by a different copy of the runtime from the others.
const lezerOverride = overrideOf('@lezer/lr')

// A describe block rather than a conditional test, so that lint can see the
// expectations are inside a test.
const describeIfOverridden = lezerOverride ? describe : describe.skip

describeIfOverridden('the @lezer/lr override', () => {
  test('every grammar gets the @lezer/lr override', () => {
    const references = [
      ...section('snapshots').matchAll(/^ {6}'@lezer\/lr': (\S+)$/gm),
    ].map((match) => match[1])

    expect(versionsOf('@lezer/lr')).toEqual([])
    expect(references.length).toBeGreaterThan(0)
    references.forEach((reference) => {
      expect(reference).toBe(`'${lezerOverride}'`)
    })
  })
})
