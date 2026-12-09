import React, { useCallback } from 'react'
import { useThemeObserver } from '@/hooks/use-theme-observer'
import { useTheme } from '../settings/theme-preference-form'

export type ThemeToggleButtonProps = {
  defaultTheme: string
  links: { update: string }
}

export default function ThemeToggleButton({
  links,
  defaultTheme,
}: ThemeToggleButtonProps): JSX.Element {
  const { explicitTheme } = useThemeObserver(links.update)
  const { handleThemeUpdate } = useTheme(defaultTheme, links)

  const switchToDarkTheme = useCallback(
    (e) => {
      handleThemeUpdate({ value: 'dark' }, e)
    },
    [handleThemeUpdate]
  )
  const switchToLightTheme = useCallback(
    (e) => {
      handleThemeUpdate({ value: 'light' }, e)
    },
    [handleThemeUpdate]
  )

  return (
    // 24 is the padding of nav-elements' label
    <div className="ms-24">
      <button
        onClick={(e) => {
          explicitTheme === 'theme-light' ||
          explicitTheme === 'theme-sepia' ||
          explicitTheme === 'theme-pink' ||
          explicitTheme === 'theme-paper'
            ? switchToDarkTheme(e)
            : switchToLightTheme(e)
        }}
        className="toggle-button"
      >
        <label className="switch">
          <input
            type="checkbox"
            readOnly
            checked={
              explicitTheme === 'theme-dark' ||
              explicitTheme === 'theme-accessibility-dark' ||
              explicitTheme === 'theme-matrix' ||
              explicitTheme === 'theme-amber' ||
              explicitTheme === 'theme-synthwave'
            }
          />
          <span className="slider round" />
        </label>
      </button>
    </div>
  )
}
