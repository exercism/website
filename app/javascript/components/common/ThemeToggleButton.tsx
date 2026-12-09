// i18n-key-prefix: themeToggleButton
// i18n-namespace: components/common/ThemeToggleButton.tsx
import React, { useCallback } from 'react'
import { useThemeObserver } from '@/hooks/use-theme-observer'
import { useTheme } from '../settings/theme-preference-form'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { Trans } from 'react-i18next'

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
          explicitTheme === 'theme-light' || explicitTheme === 'theme-sepia'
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
              explicitTheme === 'theme-accessibility-dark'
            }
          />
          <span className="slider round" />
        </label>
      </button>
    </div>
  )
}

export function DisabledThemeSelectorTooltip({
  insidersLink,
}: {
  insidersLink: string
}): JSX.Element {
  const { t } = useAppTranslation('components/common/ThemeToggleButton.tsx')
  return (
    <div className="flex text-14 font-medium">
      <Trans
        i18nKey="themeToggleButton.joinInsiders"
        ns="components/common/ThemeToggleButton.tsx"
        components={[
          <a
            key="link"
            className="text-14 text-[#F7B000] underline"
            href={insidersLink}
          />,
        ]}
      />
    </div>
  )
}
