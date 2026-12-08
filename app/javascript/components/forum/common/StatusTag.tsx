import React from 'react'
import styles from './StatusTag.module.css'

// Says whether a thread has an answer.
export function StatusTag({ isSolved }: { isSolved: boolean }) {
  return (
    <span
      className={`${styles.tag} ${isSolved ? styles.solved : styles.unsolved}`}
    >
      {isSolved ? 'Solved' : 'Unsolved'}
    </span>
  )
}
