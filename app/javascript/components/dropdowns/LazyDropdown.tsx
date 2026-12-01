import React, { lazy, Suspense, useState } from 'react'
import { DropdownButton } from './DropdownButton'
import type { MenuButton } from './DropdownButton'
import type { MenuItem, PendingAction } from './Dropdown'

const Dropdown = lazy(() => import('./Dropdown'))

// Shows the menu button straight away while the menu itself loads. A click or
// arrow key on the button in that time is replayed once the menu has loaded,
// and focus moves to the real button, so neither is lost.
export function LazyDropdown({
  menuButton,
  menuItems,
}: {
  menuButton: MenuButton
  menuItems: MenuItem[]
}): JSX.Element {
  const [pendingAction, setPendingAction] = useState<PendingAction | null>(null)
  const [focused, setFocused] = useState(false)

  const fallback = (
    <DropdownButton
      menuButton={menuButton}
      aria-haspopup
      onClick={() =>
        setPendingAction((action) => (action === 'click' ? null : 'click'))
      }
      onKeyDown={(e) => {
        if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
          e.preventDefault()
          setPendingAction(e.key)
        }
      }}
      onFocus={() => setFocused(true)}
      onBlur={() => setFocused(false)}
    />
  )

  return (
    <Suspense fallback={fallback}>
      <Dropdown
        menuButton={menuButton}
        menuItems={menuItems}
        pendingAction={pendingAction}
        autoFocus={focused}
      />
    </Suspense>
  )
}
