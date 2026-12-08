import React, { type ReactNode } from 'react'
import styles from './Field.module.css'

// A field in the advanced search, with its label above it. A field that names
// its control (htmlFor) gets a real label. The forum's dropdowns carry their
// own aria-label, so their label is only for the eye.
export function Field({
  label,
  htmlFor,
  children,
}: {
  label: string
  htmlFor?: string
  children: ReactNode
}) {
  return (
    <div>
      <FieldLabel htmlFor={htmlFor}>{label}</FieldLabel>
      {children}
    </div>
  )
}

export function FieldLabel({
  htmlFor,
  className = '',
  children,
}: {
  htmlFor?: string
  className?: string
  children: ReactNode
}) {
  const classes = `${styles.label} ${className}`.trim()
  return htmlFor ? (
    <label htmlFor={htmlFor} className={classes}>
      {children}
    </label>
  ) : (
    <div className={classes} aria-hidden="true">
      {children}
    </div>
  )
}
