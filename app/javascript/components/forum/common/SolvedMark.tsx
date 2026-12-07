import React from 'react'
import { SquareTickIcon } from '../icons'
import styles from './SolvedMark.module.css'

// The green ticked box of a solved thread. It is 18px, or --solved-size.
export function SolvedMark({ className = '' }: { className?: string }) {
  return (
    <span
      role="img"
      aria-label="Solved"
      title="Solved"
      className={`${styles.mark} ${className}`}
    >
      <SquareTickIcon className={styles.icon} />
    </span>
  )
}
