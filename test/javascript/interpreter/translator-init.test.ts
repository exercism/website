// The test setup retries failed tests, and by then i18next would have
// finished a late init. Loading a fresh copy of the translator inside the
// test means every attempt checks the state straight after import.
describe('translator initialisation', () => {
  test('is ready synchronously after import', () => {
    jest.isolateModules(() => {
      // eslint-disable-next-line @typescript-eslint/no-var-requires
      const { getLanguage, translate } = require('@/interpreter/translator')

      expect(getLanguage()).toBe('en')
      expect(
        translate('error.syntax.UnknownCharacter', { character: '#' })
      ).toBe("Unknown character: '#'.")
    })
  })
})
