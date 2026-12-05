const load = () => {
  let consumer
  jest.isolateModules(() => {
    consumer =
      require('../../../app/javascript/utils/action-cable-consumer').default
  })
  return consumer
}

jest.unmock('../../../app/javascript/utils/action-cable-consumer')
jest.mock('@rails/actioncable', () => {
  const createConsumer = jest.fn(() => ({}))
  return { createConsumer }
})

describe('action-cable-consumer', () => {
  beforeEach(() => {
    delete window.$$actionCableConsumer
    require('@rails/actioncable').createConsumer.mockClear()
  })

  test('creates a consumer and exposes it on window', () => {
    const consumer = load()

    expect(require('@rails/actioncable').createConsumer).toHaveBeenCalledTimes(
      1
    )
    expect(window.$$actionCableConsumer).toBe(consumer)
  })

  test('a second evaluation of the module (the other bundle) reuses the first consumer', () => {
    const first = load()
    const second = load()

    expect(second).toBe(first)
    expect(require('@rails/actioncable').createConsumer).toHaveBeenCalledTimes(
      1
    )
  })
})
