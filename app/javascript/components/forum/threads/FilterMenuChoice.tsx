import React from 'react'
import { CheckIcon } from '../icons'
import styles from './FilterMenuChoice.module.css'

// A choice in the Filter menu: a checkbox drawn as the forum's own box, and the
// number of threads it would list.
export function FilterMenuChoice({
  label,
  checked,
  count,
  onChange,
}: {
  label: string
  checked: boolean
  count?: number
  onChange: () => void
}) {
  return (
    <label className={styles.choice}>
      <input type="checkbox" checked={checked} onChange={onChange} />
      <span className={styles.box} aria-hidden="true">
        <CheckIcon />
      </span>
      {label}
      {count !== undefined && <small aria-hidden="true">{count}</small>}
    </label>
  )
}
