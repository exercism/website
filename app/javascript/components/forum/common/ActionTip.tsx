import React, { type ReactElement } from 'react'
import { GenericTooltip } from '@/components/misc/Tooltip'
import type { Placement } from '@floating-ui/react'

// The site's tooltip, pointing at the middle of an icon button, or of an
// element outside React.
export function ActionTip({
  label,
  disabled,
  className,
  placement,
  reference,
  open,
  followCursor = false,
  children,
}: {
  label: string
  disabled?: boolean
  // Extra classes for the tooltip, such as a narrower width for a sentence.
  className?: string
  // Where it sits against the button. It sits above unless this says otherwise.
  placement?: Placement
  // An element outside React to point at, such as a spoiler in a post, in
  // place of children. It shows while open is true.
  reference?: HTMLElement | null
  open?: boolean
  // Sits just above the pointer, for a large element such as a spoiler.
  followCursor?: boolean
  children?: ReactElement
}) {
  return (
    <GenericTooltip
      content={label}
      className={`text-14 font-medium ${className ?? ''}`.trim()}
      followCursor={followCursor ? 'both' : false}
      disabled={disabled}
      placement={placement}
      reference={reference}
      open={open}
    >
      {children}
    </GenericTooltip>
  )
}
