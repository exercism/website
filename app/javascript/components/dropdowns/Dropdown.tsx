import React, { useCallback, useLayoutEffect, useRef } from 'react'
import { useDropdown } from './useDropdown'
import { DropdownButton } from './DropdownButton'
import type { MenuButton } from './DropdownButton'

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
        // On a phone the header's menus stretch this panel over the whole
        // screen (site-header.css), so its empty part is a backdrop and a tap
        // there closes the menu. Closing on the click, not the mousedown,
        // keeps the panel in place until the click has landed on it, so the
        // tap can't also follow a link underneath. Elsewhere the panel is
        // the size of the list, so the list is always the target.
        <div
          {...panelAttributes}
          onClick={(e) => {
            if (e.target === e.currentTarget) setOpen(false)
          }}
        >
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
