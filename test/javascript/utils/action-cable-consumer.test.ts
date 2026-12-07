jest.unmock('@/utils/action-cable-consumer')

test('a channel can subscribe when the browser cannot open the cable URL', async () => {
  // The consumer reads the URL as the module loads
  document.head.innerHTML =
    '<meta name="action-cable-url" content="wss://exa mple.org/cable">'
  const { default: consumer } = await import('@/utils/action-cable-consumer')

  expect(() =>
    consumer.subscriptions.create({ channel: 'IterationChannel', uuid: '123' })
  ).not.toThrow()
  expect(consumer.connection.isActive()).toBe(false)
})
