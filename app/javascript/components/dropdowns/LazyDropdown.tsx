import React, { lazy, Suspense, useLayoutEffect, useRef, useState } from 'react'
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
  const standInHadFocus = useRef(false)

  return (
    <Suspense
      fallback={
        <StandInButton
          menuButton={menuButton}
          onAction={setPendingAction}
          hadFocus={standInHadFocus}
        />
      }
    >
      <Dropdown
        menuButton={menuButton}
        menuItems={menuItems}
        pendingAction={pendingAction}
        standInHadFocus={standInHadFocus}
      />
    </Suspense>
  )
}

function StandInButton({
  menuButton,
  onAction,
  hadFocus,
}: {
  menuButton: MenuButton
  onAction: React.Dispatch<React.SetStateAction<PendingAction | null>>
  hadFocus: React.MutableRefObject<boolean>
}): JSX.Element {
  const ref = useRef<HTMLButtonElement>(null)

  // Focus is read as the button goes, rather than tracked with state, because
  // a re-render on focus could swap in the real button between the mousedown
  // and the click, and the click would then be lost.
  useLayoutEffect(() => {
    const button = ref.current

    return () => {
      hadFocus.current = document.activeElement === button
    }
  }, [hadFocus])

  return (
    <DropdownButton
      ref={ref}
      menuButton={menuButton}
      aria-haspopup
      onClick={() =>
        onAction((action) => (action === 'click' ? null : 'click'))
      }
      onKeyDown={(e) => {
        if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
          e.preventDefault()
          onAction(e.key)
        }
      }}
    />
  )
}
