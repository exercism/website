import React, { useLayoutEffect } from 'react'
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
  autoFocus,
}: {
  menuButton: MenuButton
  menuItems: MenuItem[]
  pendingAction?: PendingAction | null
  autoFocus?: boolean
}): JSX.Element {
  const {
    buttonAttributes,
    panelAttributes,
    listAttributes,
    itemAttributes,
    open,
  } = useDropdown(menuItems.length, undefined, {
    placement: 'bottom-start',
    offset: 8,
  })

  // Replay the pending action on mount, before the first paint, so the menu
  // opens as if the user had pressed the real button.
  useLayoutEffect(() => {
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
        autoFocus={autoFocus}
        {...buttonAttributes}
      />
      {open ? (
        <div {...panelAttributes}>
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
