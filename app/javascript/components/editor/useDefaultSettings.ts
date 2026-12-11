import { useMemo, useState } from 'react'
import { useLocalStorage } from '@/utils/use-storage'
import { Keybindings, Themes, EditorSettings } from './types'

// The settings a student picks in the editor's settings menu. They are saved
// once for the whole site, not per track, because they describe how the
// student likes to work (an Accessibility tab mode, say) rather than anything
// about the track. Tab size and soft tabs are left out on purpose: they come
// from each track's config.
export type StoredEditorSettings = Pick<
  EditorSettings,
  'wrap' | 'tabBehavior' | 'keybindings'
>

export const EDITOR_SETTINGS_STORAGE_KEY = 'editor-settings'

const ALLOWED_VALUES: {
  [K in keyof StoredEditorSettings]: readonly StoredEditorSettings[K][]
} = {
  wrap: ['on', 'off'],
  tabBehavior: ['captured', 'default'],
  keybindings: Object.values(Keybindings),
}

// Keep only the stored values we recognise, so a corrupt or out-of-date entry
// falls back to the defaults instead of breaking the editor.
export function parseStoredEditorSettings(
  value: unknown
): Partial<StoredEditorSettings> {
  if (typeof value !== 'object' || value === null || Array.isArray(value)) {
    return {}
  }

  const stored = value as Record<string, unknown>
  const settings: Partial<StoredEditorSettings> = {}

  for (const key of Object.keys(ALLOWED_VALUES) as Array<
    keyof StoredEditorSettings
  >) {
    const allowed = ALLOWED_VALUES[key] as readonly unknown[]

    if (allowed.includes(stored[key])) {
      Object.assign(settings, { [key]: stored[key] })
    }
  }

  return settings
}

function getThemeSetting() {
  const body = document.querySelector('body')
  const prefersDark =
    window.matchMedia &&
    window.matchMedia('(prefers-color-scheme: dark)').matches
  if (!body) return

  const currentTheme = body.classList.value.match(/theme-\S+/)?.[0]
  if (currentTheme === 'theme-matrix') return Themes.MATRIX
  if (currentTheme === 'theme-pink') return Themes.PINK
  if (currentTheme === 'theme-paper') return Themes.PAPER
  if (currentTheme === 'theme-amber') return Themes.AMBER
  if (currentTheme === 'theme-synthwave') return Themes.SYNTHWAVE
  if (
    (currentTheme === 'theme-system' && prefersDark) ||
    currentTheme === 'theme-dark'
  ) {
    return Themes.DARK
  } else return Themes.LIGHT
}

export const useDefaultSettings = (
  defaults: Partial<EditorSettings>
): [EditorSettings, (settings: EditorSettings) => void] => {
  const [stored, setStored] = useLocalStorage<unknown>(
    EDITOR_SETTINGS_STORAGE_KEY,
    {}
  )
  // The theme follows the site's theme, so it isn't saved.
  const [theme, setTheme] = useState(() => getThemeSetting()!)

  const settings = useMemo<EditorSettings>(
    () => ({
      theme,
      wrap: 'on',
      tabBehavior: 'captured',
      keybindings: Keybindings.DEFAULT,
      tabSize: 2,
      useSoftTabs: true,
      ...defaults,
      ...parseStoredEditorSettings(stored),
    }),
    [theme, defaults, stored]
  )

  const setSettings = (next: EditorSettings) => {
    setTheme(next.theme)
    setStored({
      wrap: next.wrap,
      tabBehavior: next.tabBehavior,
      keybindings: next.keybindings,
    })
  }

  return [settings, setSettings]
}
