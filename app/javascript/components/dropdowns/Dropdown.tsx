import React, { useCallback, useLayoutEffect, useRef } from 'react'
import { useDropdown } from './useDropdown'
import { DropdownButton } from './DropdownButton'
import type { MenuButton } from './DropdownButton'
import { Icon } from '@/components/common'
import { useAppTranslation } from '@/i18n/useAppTranslation'

export type MenuItem = {
  html: string
  className: string
}

// Something the user did to the stand-in button that LazyDropdown shows while
// this component loads.
export type PendingAction = 'click' | 'ArrowDown' | 'ArrowUp'

export default function Dropdown({
  menuButton,
  menuItems,
  pendingAction,
  standInHadFocus,
}: {
  menuButton: MenuButton
  menuItems: MenuItem[]
  pendingAction?: PendingAction | null
  standInHadFocus?: React.RefObject<boolean>
}): JSX.Element {
  const { t } = useAppTranslation('components/dropdowns')
  const {
    buttonAttributes,
    panelAttributes,
    listAttributes,
    itemAttributes,
    open,
    setOpen,
  } = useDropdown(menuItems.length, undefined, {
    placement: 'bottom-start',
    offset: 8,
  })

  const buttonRef = useRef<HTMLButtonElement | null>(null)
  const setButtonElement = buttonAttributes.ref
  const buttonRefCallback = useCallback(
    (element: HTMLButtonElement) => {
      buttonRef.current = element
      setButtonElement(element)
    },
    [setButtonElement]
  )

  // Take over from the stand-in on mount, before the first paint: keep its
  // focus and replay what the user did to it, so the menu opens as if they
  // had pressed the real button.
  useLayoutEffect(() => {
    if (standInHadFocus?.current) {
      buttonRef.current?.focus()
    }

    if (pendingAction === 'click') {
      buttonAttributes.onClick()
    } else if (pendingAction) {
      buttonAttributes.onKeyDown({
        key: pendingAction,
        preventDefault: () => {},
      } as React.KeyboardEvent)
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [])

  return (
    <React.Fragment>
      <DropdownButton
        menuButton={menuButton}
        {...buttonAttributes}
        ref={buttonRefCallback}
      />
      {open ? (
        <div {...panelAttributes}>
          {/* On a phone the menu fills the screen and covers the button that
              opened it, so it needs its own way out. site-header.css shows
              this only there. */}
          <button
            type="button"
            className="dropdown-close"
            onClick={() => {
              setOpen(false)
              buttonRef.current?.focus()
            }}
          >
            <Icon icon="close" alt={t('dropdown.closeMenu')} />
          </button>
          <ul
            className={`${menuButton.className}-dropdown`}
            {...listAttributes}
          >
            {menuItems.map((item, i) => {
              return (
                <li
                  key={i}
                  dangerouslySetInnerHTML={{ __html: item.html }}
                  className={item.className}
                  {...itemAttributes(i)}
                />
              )
            })}
          </ul>
        </div>
      ) : null}
    </React.Fragment>
  )
}
