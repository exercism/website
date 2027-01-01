/**
 * The test-runner interface, v3.
 * https://exercism.org/docs/building/tooling/test-runners/interface
 *
 * This is what a run resolves to. The JavaScript runner builds it in a worker,
 * and it goes to the server as-is.
 */
export interface OutputInterface {
  version: 3
  status: 'pass' | 'fail' | 'error'
  message?: string
  tests: OutputTestInterface[]
  'test-environment'?: Record<string, string>
}

export interface OutputTestInterface {
  name: string
  status: 'pass' | 'fail' | 'error'
  message?: string
  output?: string | null
  test_code: string | null
  task_id?: string
}
