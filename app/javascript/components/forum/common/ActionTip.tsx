import React, { type ReactElement } from 'react'
import { GenericTooltip } from '@/components/misc/Tooltip'
import type { Placement } from '@floating-ui/react'

// The site's tooltip, pointing at the middle of an icon button.
export function ActionTip({
  label,
  disabled,
  className,
  placement,
  children,
}: {
  label: string
  disabled?: boolean
  // Extra classes for the tooltip, such as a narrower width for a sentence.
  className?: string
  // Where it sits against the button. It sits above unless this says otherwise.
  placement?: Placement
  children: ReactElement
}) {
  return (
    <GenericTooltip
      content={label}
      className={`text-14 font-medium ${className ?? ''}`.trim()}
      followCursor={false}
      disabled={disabled}
      placement={placement}
    >
      {children}
    </GenericTooltip>
  )
}
