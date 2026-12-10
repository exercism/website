import React, { useCallback } from 'react'
import { useThemeObserver } from '@/hooks/use-theme-observer'
import { ThemeData } from '@/hooks/use-theme-observer/utils'
import { setThemeClassName, useTheme } from '../settings/theme-preference-form'
import { safeLocalStorage } from '@/utils/safe-local-storage'

export const SIGNED_OUT_THEME_KEY = 'signed-out-theme'

export type ThemeToggleButtonProps = {
  defaultTheme?: string
  links?: { update: string }
}

type SwitchTheme = (
  theme: 'dark' | 'light',
  e: React.MouseEvent<HTMLButtonElement, MouseEvent>
) => void

export default function ThemeToggleButton({
  links,
  defaultTheme,
}: ThemeToggleButtonProps): JSX.Element {
  return links ? (
    <SignedInThemeToggleButton
      links={links}
      defaultTheme={defaultTheme as string}
    />
  ) : (
    <SignedOutThemeToggleButton />
  )
}

function SignedInThemeToggleButton({
  links,
  defaultTheme,
}: {
  links: { update: string }
  defaultTheme: string
}): JSX.Element {
  const { explicitTheme } = useThemeObserver(links.update)
  const { handleThemeUpdate } = useTheme(defaultTheme, links)

  const switchTheme = useCallback<SwitchTheme>(
    (theme, e) => handleThemeUpdate({ value: theme }, e),
    [handleThemeUpdate]
  )

  return <Toggle explicitTheme={explicitTheme} switchTheme={switchTheme} />
}

function SignedOutThemeToggleButton(): JSX.Element {
  const { explicitTheme } = useThemeObserver()

  const switchTheme = useCallback<SwitchTheme>((theme, e) => {
    e.preventDefault()
    setThemeClassName(theme)
    safeLocalStorage()?.setItem(SIGNED_OUT_THEME_KEY, theme)
  }, [])

  return <Toggle explicitTheme={explicitTheme} switchTheme={switchTheme} />
}

function Toggle({
  explicitTheme,
  switchTheme,
}: {
  explicitTheme: ThemeData['explicitTheme']
  switchTheme: SwitchTheme
}): JSX.Element {
  return (
    // 24 is the padding of nav-elements' label
    <div className="ms-24">
      <button
        onClick={(e) => {
          explicitTheme === 'theme-light' || explicitTheme === 'theme-sepia'
            ? switchTheme('dark', e)
            : switchTheme('light', e)
        }}
        className="toggle-button"
      >
        <label className="switch">
          <input
            type="checkbox"
            readOnly
            checked={
              explicitTheme === 'theme-dark' ||
              explicitTheme === 'theme-accessibility-dark'
            }
          />
          <span className="slider round" />
        </label>
      </button>
    </div>
  )
}
