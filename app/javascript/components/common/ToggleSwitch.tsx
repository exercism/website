import React from 'react'

export function ToggleSwitch({
  checked,
  onToggle,
  disabled = false,
  labelledBy,
}: {
  checked: boolean
  onToggle: () => void
  disabled?: boolean
  labelledBy: string
}): JSX.Element {
  return (
    <button
      type="button"
      role="switch"
      aria-checked={checked}
      aria-labelledby={labelledBy}
      disabled={disabled}
      onClick={onToggle}
      className={`c-toggle-switch ${checked ? '--active' : ''}`}
    />
  )
}
