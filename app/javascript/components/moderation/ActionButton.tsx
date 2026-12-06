import React from 'react'

export function ActionButton({
  label,
  disabled,
  onClick,
}: {
  label: string
  disabled: boolean
  onClick: () => void
}): JSX.Element {
  return (
    <button
      type="button"
      className="btn-default btn-m"
      disabled={disabled}
      onClick={onClick}
    >
      {label}
    </button>
  )
}
