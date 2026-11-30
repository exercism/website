import { readFileSync } from 'fs'
import { join } from 'path'

const lockfile = readFileSync(
  join(__dirname, '../../../../../yarn.lock'),
  'utf8'
)

// With two copies of @lezer/highlight a language silently loses its
// highlighting, and with two copies of state or view an extension is ignored.
// Yarn adds a second copy when a package asks for a range that isn't in the
// lockfile yet. To fix it, keep the entry with a version that satisfies all the
// ranges, move the other entry's ranges onto it, and run `yarn install`.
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
])('the lockfile has one copy of %s', (name) => {
  const entries = lockfile
    .split('\n')
    .filter((line) => line.startsWith(`"${name}@`))

  expect(entries).toHaveLength(1)
})

// Once package.json has a resolution for @lezer/lr, every range of it has to
// install that package. If a range kept the original @lezer/lr, a grammar
// could be parsed by a different copy of the runtime from the others.
const resolution: string | undefined = JSON.parse(
  readFileSync(join(__dirname, '../../../../../package.json'), 'utf8')
).resolutions?.['@lezer/lr']
const testIfResolved = resolution ? test : test.skip

testIfResolved('every @lezer/lr range installs the resolution', () => {
  const lines = lockfile.split('\n')
  const entry = lines.findIndex((line) => line.startsWith('"@lezer/lr@'))

  expect(lines[entry]).toContain(resolution)
  expect(lines[entry + 2]).toMatch(
    /resolved "(file:|.*\/@exercism\/lezer-lr\/)/
  )
})
