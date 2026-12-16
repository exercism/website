import React, { useCallback, useState, useEffect, useContext } from 'react'
import { Icon } from '../../common/Icon'
import { Keybindings, Themes, EditorSettings } from '../types'
import { useDropdown } from '../../dropdowns/useDropdown'
import { FeaturesContext } from '../../Editor'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { Trans } from 'react-i18next'
import { VimrcModal } from './VimrcModal'

const THEMES = [
  { label: 'Light', value: Themes.LIGHT },
  { label: 'Dark', value: Themes.DARK },
]

const KEYBINDINGS = [
  { label: 'Default', value: Keybindings.DEFAULT },
  { label: 'Vim', value: Keybindings.VIM },
  { label: 'Emacs', value: Keybindings.EMACS },
]

const WRAP = [
  { label: 'On', value: 'on' },
  { label: 'Off', value: 'off' },
]

const TAB_MODE = [
  { label: 'Editor', value: 'captured' },
  { label: 'Accessibility', value: 'default' },
]

type SettingProp = {
  title: string
  value: string | Keybindings
  options: { label: string; value: string | Keybindings }[]
  set: (value: string) => void
  footer?: React.ReactNode
}

const Setting = React.forwardRef<
  HTMLLIElement,
  React.HTMLProps<HTMLLIElement> & SettingProp
>(({ title, options, value, set, footer, ...props }, ref) => {
  const handleKeyDown = useCallback(
    (e) => {
      const index = options.findIndex((option) => option.value === value)

      switch (e.key) {
        case 'ArrowRight': {
          e.preventDefault()
          const nextIndex = (index + options.length + 1) % options.length

          set(options[nextIndex].value)

          break
        }
        case 'ArrowLeft': {
          e.preventDefault()
          const nextIndex = (index + options.length - 1) % options.length

          set(options[nextIndex].value)

          break
        }
        default: {
          if (!props.onKeyDown) {
            return
          }

          props.onKeyDown(e)

          break
        }
      }
    },
    [options, props, set, value]
  )

  return (
    <li ref={ref} className="setting" {...props} onKeyDown={handleKeyDown}>
      <div className="name">{title}</div>
      <div className="options">
        {options.map((option) => (
          <label key={option.value}>
            <input
              type="radio"
              value={option.value}
              name={title}
              checked={value === option.value}
              onChange={(e) => {
                set(e.target.value)
              }}
            />
            <div className="label">{option.label}</div>
          </label>
        ))}
      </div>
      {footer ? <div className="footer">{footer}</div> : null}
    </li>
  )
})

export function Settings({
  settings,
  setSettings,
  vimrc,
  setVimrc,
  updateVimrcEndpoint,
}: {
  settings: EditorSettings
  setSettings: (settings: EditorSettings) => void
  vimrc: string
  setVimrc: (vimrc: string) => void
  updateVimrcEndpoint: string
}): JSX.Element {
  const { t } = useAppTranslation('components/editor/header')
  const features = useContext(FeaturesContext)
  const [localKeybindings, setLocalKeybindings] = useState(settings.keybindings)
  const [vimrcModalOpen, setVimrcModalOpen] = useState(false)
  const handleThemeChange = useCallback(
    (theme) => {
      setSettings({ ...settings, theme: theme })
    },
    [setSettings, settings]
  )

  const handleWrapChange = useCallback(
    (wrap) => {
      setSettings({ ...settings, wrap: wrap })
    },
    [setSettings, settings]
  )

  const handleTabBehaviorChange = useCallback(
    (tabBehavior) => {
      setSettings({ ...settings, tabBehavior: tabBehavior })
    },
    [setSettings, settings]
  )

  const dropdownOptions: SettingProp[] = [
    {
      title: t('settings.theme'),
      value: settings.theme,
      options: THEMES.map((theme) => ({
        ...theme,
        label: t(`settings.${theme.label.toLowerCase()}`),
      })),
      set: handleThemeChange,
    },
    {
      title: t('settings.keybindings'),
      value: localKeybindings,
      options: KEYBINDINGS.map((keybinding) => ({
        ...keybinding,
        label: t(`settings.${keybinding.label.toLowerCase()}`),
      })),
      set: (keybinding) => setLocalKeybindings(keybinding as Keybindings),
      footer:
        localKeybindings === Keybindings.VIM ? (
          <>
            <Trans
              i18nKey="settings.manageVimrc"
              ns="components/editor/header"
              components={[
                <button
                  key="vimrc"
                  type="button"
                  onClick={() => {
                    setOpen(false)
                    setVimrcModalOpen(true)
                  }}
                />,
              ]}
            />
            <span className="sr-only">
              {t('settings.manageVimrcKeyboardHint')}
            </span>
          </>
        ) : null,
    },
    {
      title: t('settings.wrap'),
      value: settings.wrap,
      options: WRAP.map((wrap) => ({
        ...wrap,
        label: t(`settings.${wrap.label.toLowerCase()}`),
      })),
      set: handleWrapChange,
    },
    {
      title: t('settings.tabMode'),
      value: settings.tabBehavior,
      options: TAB_MODE.map((tabMode) => ({
        ...tabMode,
        label: t(`settings.${tabMode.label.toLowerCase()}`),
      })),
      set: handleTabBehaviorChange,
    },
  ]

  const optionsToShow = dropdownOptions.filter((option) => {
    switch (option.title) {
      case t('settings.theme'):
        return features.theme
      default:
        return true
    }
  })

  const {
    buttonAttributes,
    panelAttributes,
    listAttributes,
    itemAttributes,
    open,
    setOpen,
  } = useDropdown(optionsToShow.length, undefined, {
    placement: 'bottom-end',
    // Past the cog's end, so the panel's pointer (editor.css) clears its
    // rounded corner and sits under the cog.
    offset: { mainAxis: 10, crossAxis: 12 },
  })

  useEffect(() => {
    if (open) {
      return
    }

    if (settings.keybindings === localKeybindings) {
      return
    }

    setSettings({ ...settings, keybindings: localKeybindings })
  }, [localKeybindings, open, setSettings, settings])

  return (
    <React.Fragment>
      <button className="settings-btn" {...buttonAttributes}>
        <Icon icon="settings" alt={t('settings.settings')} />
      </button>
      {open ? (
        <div
          {...panelAttributes}
          tabIndex={-1}
          role="dialog"
          aria-label={t('settings.editorConfigurationLabel')}
          className="settings-dialog"
        >
          <ul {...listAttributes}>
            {optionsToShow.map((option, i) => {
              return (
                <Setting
                  key={option.title}
                  {...option}
                  {...itemAttributes(i)}
                />
              )
            })}
          </ul>
        </div>
      ) : null}
      {vimrcModalOpen ? (
        <VimrcModal
          open
          onClose={() => setVimrcModalOpen(false)}
          vimrc={vimrc}
          onSave={setVimrc}
          endpoint={updateVimrcEndpoint}
        />
      ) : null}
    </React.Fragment>
  )
}
