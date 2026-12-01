import React from 'react'
import { useDropdown } from './useDropdown'
import { DropdownButton } from './DropdownButton'
import type { MenuButton } from './DropdownButton'

type MenuItem = {
  html: string
  className: string
}

export default function Dropdown({
  menuButton,
  menuItems,
}: {
  menuButton: MenuButton
  menuItems: MenuItem[]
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

  return (
    <React.Fragment>
      <DropdownButton menuButton={menuButton} {...buttonAttributes} />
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
