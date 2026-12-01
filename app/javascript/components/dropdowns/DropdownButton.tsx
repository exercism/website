import React from 'react'

export type MenuButton = {
  label: string
  className: string
  extraClassNames?: string[]
  html: string
}

// This file is kept separate from the lazy-loaded Dropdown so the main pack can
// show the same button while Dropdown loads, without layout jumps.
export function DropdownButton({
  menuButton,
  ...props
}: { menuButton: MenuButton } & React.ComponentPropsWithRef<'button'>) {
  return (
    <button
      className={`${menuButton.className} ${
        menuButton.extraClassNames ? menuButton.extraClassNames.join(' ') : ''
      }`}
      dangerouslySetInnerHTML={{ __html: menuButton.html }}
      aria-label={menuButton.label}
      {...props}
    />
  )
}
