import React, { useEffect, useRef, useState, type FormEvent } from 'react'
import {
  browserTimeZone,
  buildTimeTag,
  localDateValue,
  localTimeValue,
} from '@/utils/forum/local-time'
import styles from './DatePicker.module.css'

interface DatePickerProps {
  // Called with the <time> HTML to insert into the post.
  onInsert: (html: string) => void
  onClose: () => void
}

// A small form under the composer's toolbar for choosing a date and an
// optional time. It starts on the current date and time, in the author's
// time zone. Clearing the time inserts the date alone.
export function DatePicker({ onInsert, onClose }: DatePickerProps) {
  const ref = useRef<HTMLFormElement>(null)
  const [timeZone] = useState(browserTimeZone)
  const [now] = useState(() => new Date())
  const [date, setDate] = useState(() => localDateValue(now, timeZone))
  const [time, setTime] = useState(() => localTimeValue(now, timeZone))

  useEffect(() => {
    // The toolbar's Date button closes the picker itself.
    const closeOnOutsideClick = (event: MouseEvent) => {
      const target = event.target as Element
      if (
        ref.current &&
        !ref.current.contains(target) &&
        !target.closest?.('[data-date-picker-toggle]')
      ) {
        onClose()
      }
    }
    document.addEventListener('mousedown', closeOnOutsideClick)
    return () => document.removeEventListener('mousedown', closeOnOutsideClick)
  }, [onClose])

  const submit = (event: FormEvent) => {
    event.preventDefault()
    if (date === '') {
      return
    }
    onInsert(buildTimeTag(date, time === '' ? null : time, timeZone))
  }

  return (
    <form
      ref={ref}
      className={styles.picker}
      onSubmit={submit}
      onKeyDown={(event) => {
        if (event.key === 'Escape') {
          event.preventDefault()
          event.stopPropagation()
          onClose()
        }
      }}
      aria-label="Insert a date"
    >
      <div className={styles.fields}>
        <label className={styles.field}>
          <span>Date</span>
          <input
            type="date"
            value={date}
            required
            autoFocus
            onChange={(event) => setDate(event.target.value)}
          />
        </label>
        <label className={styles.field}>
          <span>Time (optional)</span>
          <input
            type="time"
            value={time}
            onChange={(event) => setTime(event.target.value)}
          />
        </label>
      </div>
      <p className={styles.hint}>
        In your time zone ({timeZone}). Readers see it in theirs.
      </p>
      <div className={styles.buttons}>
        <button type="button" className="btn-default btn-xs" onClick={onClose}>
          Cancel
        </button>
        <button type="submit" className="btn-primary btn-xs">
          Insert
        </button>
      </div>
    </form>
  )
}
