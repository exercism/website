import { AbortedRunError } from './errors'
import { OutputInterface } from './types'

/**
 * Run an exercise's tests in the browser, for the tracks that can.
 *
 * Only JavaScript can. Its runner is an npm package, which runs the tests in a
 * worker registered in packs/application.tsx.
 *
 * For any other language this returns null, and the caller runs the tests on
 * the server, which is always available.
 */
export async function runTests(
  language: string,
  slug: string,
  files: Record<string, string>,
  userPaths: string[],
  signal?: AbortSignal
): Promise<OutputInterface | null> {
  if (language !== 'javascript') return null

  const { runTests: runJs } = await import(
    '@exercism/javascript-browser-test-runner'
  )
  try {
    return (await runJs(slug, files, userPaths, signal)) as OutputInterface
  } catch (error) {
    // The package throws its own abort error. Turn it into ours, so the
    // caller treats a cancelled run as cancelled and doesn't fall back to
    // the server.
    if (signal?.aborted) throw new AbortedRunError()
    throw error
  }
}
