import React from 'react'
import { GraphicalIcon } from '@/components/common'
import type { Theme } from '../ThemePreferenceForm'
import { useAppTranslation } from '@/i18n/useAppTranslation'

const THEME_BUTTON_SIZE = 130
export function ThemeButton({
  theme,
  currentTheme,
  onClick,
}: {
  theme: Theme
  onClick: React.MouseEventHandler<HTMLButtonElement>
  currentTheme: string
}): JSX.Element {
  const { t } = useAppTranslation('components/settings/theme-preference-form')
  const selected = theme.value === currentTheme

  return (
    <div className="flex flex-col gap-16 items-center">
      <button
        type="submit"
        disabled={selected}
        value={theme.value}
        id={`${theme.value}-theme`}
        style={{
          height: `${THEME_BUTTON_SIZE}px`,
          width: `${THEME_BUTTON_SIZE}px`,
          background: `${theme.background}`,
        }}
        className={`theme-preference-form-button flex items-center justify-center border-1 border-borderColor6 rounded-8 ${
          selected && '--selected-theme'
        } ${theme.value === 'sepia' && 'sepia'}`}
        onClick={onClick}
      >
        <GraphicalIcon icon={theme.icon} height={64} width={64} />
      </button>
      <label
        className="text-p text-15 font-semibold"
        htmlFor={`${theme.value}-theme`}
      >
        {t(`themeButton.themes.${theme.value}`, theme.label)}
      </label>
    </div>
  )
}
