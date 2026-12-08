import React, { type ReactElement } from 'react'
import { GenericTooltip } from '@/components/misc/Tooltip'

// The site's tooltip, pointing at the middle of an icon button.
export function ActionTip({
  label,
  disabled,
  children,
}: {
  label: string
  disabled?: boolean
  children: ReactElement
}) {
  return (
    <GenericTooltip
      content={label}
      className="text-14 font-medium"
      followCursor={false}
      disabled={disabled}
    >
      {children}
    </GenericTooltip>
  )
}
