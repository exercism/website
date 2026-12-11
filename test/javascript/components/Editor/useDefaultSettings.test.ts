import { renderHook, act } from '@testing-library/react'
import {
  EDITOR_SETTINGS_STORAGE_KEY,
  parseStoredEditorSettings,
  useDefaultSettings,
} from '@/components/editor/useDefaultSettings'
import { Keybindings, Themes } from '@/components/editor/types'

beforeEach(() => {
  localStorage.clear()
})

const trackSettings = { tabSize: 4, useSoftTabs: false }

test('uses the defaults when nothing is saved', () => {
  const { result } = renderHook(() => useDefaultSettings(trackSettings))

  expect(result.current[0]).toMatchObject({
    wrap: 'on',
    tabBehavior: 'captured',
    keybindings: Keybindings.DEFAULT,
    tabSize: 4,
    useSoftTabs: false,
  })
})

test('reads the saved settings back', () => {
  localStorage.setItem(
    EDITOR_SETTINGS_STORAGE_KEY,
    JSON.stringify({
      wrap: 'off',
      tabBehavior: 'default',
      keybindings: Keybindings.VIM,
    })
  )

  const { result } = renderHook(() => useDefaultSettings(trackSettings))

  expect(result.current[0]).toMatchObject({
    wrap: 'off',
    tabBehavior: 'default',
    keybindings: Keybindings.VIM,
  })
})

test('saves the student-chosen settings but not the track ones', () => {
  const { result } = renderHook(() => useDefaultSettings(trackSettings))

  act(() => {
    result.current[1]({
      ...result.current[0],
      wrap: 'off',
      tabBehavior: 'default',
      tabSize: 8,
      useSoftTabs: true,
    })
  })

  expect(result.current[0]).toMatchObject({
    wrap: 'off',
    tabBehavior: 'default',
    tabSize: 4,
    useSoftTabs: false,
  })
  expect(
    JSON.parse(localStorage.getItem(EDITOR_SETTINGS_STORAGE_KEY) as string)
  ).toEqual({
    wrap: 'off',
    tabBehavior: 'default',
    keybindings: Keybindings.DEFAULT,
  })
})

test('keeps tab size and soft tabs from the track even if they were saved', () => {
  localStorage.setItem(
    EDITOR_SETTINGS_STORAGE_KEY,
    JSON.stringify({ tabSize: 8, useSoftTabs: true })
  )

  const { result } = renderHook(() => useDefaultSettings(trackSettings))

  expect(result.current[0]).toMatchObject({ tabSize: 4, useSoftTabs: false })
})

test('falls back to the defaults when the saved value is not valid JSON', () => {
  localStorage.setItem(EDITOR_SETTINGS_STORAGE_KEY, '{oops')

  const { result } = renderHook(() => useDefaultSettings(trackSettings))

  expect(result.current[0]).toMatchObject({
    wrap: 'on',
    tabBehavior: 'captured',
  })
})

test('uses the Matrix editor theme with the Matrix site theme', () => {
  document.body.classList.add('theme-matrix')

  const { result } = renderHook(() => useDefaultSettings(trackSettings))

  expect(result.current[0].theme).toBe(Themes.MATRIX)
  document.body.classList.remove('theme-matrix')
})

test('uses the Pink editor theme with the Pink site theme', () => {
  document.body.classList.add('theme-pink')

  const { result } = renderHook(() => useDefaultSettings(trackSettings))

  expect(result.current[0].theme).toBe(Themes.PINK)
  document.body.classList.remove('theme-pink')
})

test('uses the Paper editor theme with the Paper site theme', () => {
  document.body.classList.add('theme-paper')

  const { result } = renderHook(() => useDefaultSettings(trackSettings))

  expect(result.current[0].theme).toBe(Themes.PAPER)
  document.body.classList.remove('theme-paper')
})

test('uses the Amber editor theme with the Amber site theme', () => {
  document.body.classList.add('theme-amber')

  const { result } = renderHook(() => useDefaultSettings(trackSettings))

  expect(result.current[0].theme).toBe(Themes.AMBER)
  document.body.classList.remove('theme-amber')
})

test('uses the Synthwave editor theme with the Synthwave site theme', () => {
  document.body.classList.add('theme-synthwave')

  const { result } = renderHook(() => useDefaultSettings(trackSettings))

  expect(result.current[0].theme).toBe(Themes.SYNTHWAVE)
  document.body.classList.remove('theme-synthwave')
})

describe('parseStoredEditorSettings', () => {
  test.each([null, undefined, 'off', 42, ['off'], true])(
    'ignores %p',
    (value) => {
      expect(parseStoredEditorSettings(value)).toEqual({})
    }
  )

  test('keeps only the recognised values', () => {
    expect(
      parseStoredEditorSettings({
        wrap: 'sometimes',
        tabBehavior: 'default',
        keybindings: 'nano',
        theme: 'dark',
      })
    ).toEqual({ tabBehavior: 'default' })
  })
})
