import React from 'react'

// A decision on a queued user or post, styled as the moderation band on a
// forum post is: a small white button, with an icon if it has one. A red one
// is for decisions that take something away.
export function ActionButton({
  label,
  icon,
  tone = 'default',
  disabled,
  onClick,
}: {
  label: string
  icon?: React.ReactNode
  tone?: 'default' | 'approve' | 'danger'
  disabled: boolean
  onClick: () => void
}): JSX.Element {
  return (
    <button
      type="button"
      className={`c-moderation-action --${tone}`}
      disabled={disabled}
      onClick={onClick}
    >
      {icon}
      {label}
    </button>
  )
}
