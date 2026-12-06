const mockReload = jest.fn()
jest.mock('@inertiajs/react', () => ({ router: { reload: mockReload } }))

// The module keeps the time of the last reload, so each test loads its own copy.
async function loadRequestPropsReload(): Promise<(delay?: number) => void> {
  jest.resetModules()
  const { requestPropsReload } = await import('@/utils/moderation/reload-props')

  return requestPropsReload
}

beforeEach(() => {
  jest.useFakeTimers('modern')
  jest.setSystemTime(new Date('2026-12-03T09:00:00Z'))
  mockReload.mockClear()
})
afterEach(() => jest.useRealTimers())

test('reloads every prop but the head tags', async () => {
  const requestPropsReload = await loadRequestPropsReload()

  requestPropsReload()
  jest.advanceTimersByTime(0)

  expect(mockReload).toHaveBeenCalledTimes(1)
  expect(mockReload).toHaveBeenCalledWith({ except: ['meta'] })
})

test('several requests close together make one reload', async () => {
  const requestPropsReload = await loadRequestPropsReload()

  requestPropsReload()
  requestPropsReload()
  requestPropsReload()
  jest.advanceTimersByTime(0)

  expect(mockReload).toHaveBeenCalledTimes(1)
})

test('an earlier request replaces a later one', async () => {
  const requestPropsReload = await loadRequestPropsReload()

  requestPropsReload(1500)
  requestPropsReload()
  jest.advanceTimersByTime(0)
  expect(mockReload).toHaveBeenCalledTimes(1)

  jest.advanceTimersByTime(5000)
  expect(mockReload).toHaveBeenCalledTimes(1)
})

test('keeps reloads at least a second apart', async () => {
  const requestPropsReload = await loadRequestPropsReload()

  requestPropsReload()
  jest.advanceTimersByTime(0)
  requestPropsReload()
  jest.advanceTimersByTime(999)
  expect(mockReload).toHaveBeenCalledTimes(1)

  jest.advanceTimersByTime(1)
  expect(mockReload).toHaveBeenCalledTimes(2)
})
