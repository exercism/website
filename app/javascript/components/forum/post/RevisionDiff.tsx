import React from 'react'
import type { DiffLine, DiffRow } from '@/utils/forum/revision-diff'
import { diffMarkdown } from '@/utils/forum/revision-diff'
import styles from './RevisionDiff.module.css'

interface RevisionDiffProps {
  before: string
  after: string
  beforeLabel: string
  afterLabel: string
}

// The two versions' markdown side by side, with each line of the older version
// level with the line that replaced it. On a phone the sides stack, old above
// new.
export function RevisionDiff({
  before,
  after,
  beforeLabel,
  afterLabel,
}: RevisionDiffProps) {
  const rows = diffMarkdown(before, after)
  return (
    <div className={styles.diff}>
      <DiffSide label={beforeLabel} side="before" rows={rows} />
      <DiffSide label={afterLabel} side="after" rows={rows} />
    </div>
  )
}

function DiffSide({
  label,
  side,
  rows,
}: {
  label: string
  side: 'before' | 'after'
  rows: DiffRow[]
}) {
  return (
    <section
      className={`${styles.side} ${
        side === 'before' ? styles.beforeSide : styles.afterSide
      }`}
      aria-label={label}
    >
      <h3 className={styles.label}>{label}</h3>
      {rows.map((row, index) => (
        <Line key={index} line={row[side]} row={index + 2} />
      ))}
    </section>
  )
}

// Each line sets its grid row, so that on a wide screen both sides share rows
// and a line that wraps on one side keeps the other side level with it.
function Line({ line, row }: { line: DiffLine | null; row: number }) {
  if (line === null) {
    return (
      <div
        className={styles.filler}
        style={{ gridRow: row }}
        aria-hidden="true"
      />
    )
  }
  return (
    <div
      className={
        line.kind === 'same'
          ? styles.line
          : `${styles.line} ${styles[line.kind]}`
      }
      style={{ gridRow: row }}
    >
      {line.parts.map((part, index) => (
        <Part
          key={index}
          text={part.text}
          changed={part.changed}
          kind={line.kind}
        />
      ))}
    </div>
  )
}

function Part({
  text,
  changed,
  kind,
}: {
  text: string
  changed: boolean
  kind: DiffLine['kind']
}) {
  if (changed && kind === 'removed') {
    return <del className={styles.removedText}>{text}</del>
  }
  if (changed && kind === 'added') {
    return <ins className={styles.addedText}>{text}</ins>
  }
  return text
}
