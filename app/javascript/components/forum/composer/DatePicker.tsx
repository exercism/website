import React, { useEffect, useRef, useState } from 'react'
import {
  browserTimeZone,
  buildTimeTag,
  localDateValue,
  localTimeValue,
} from '@/utils/forum/local-time'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import styles from './DatePicker.module.css'

interface DatePickerProps {
  // Called with the <time> HTML to insert into the post.
  onInsert: (html: string) => void
  onClose: () => void
}

// A small panel under the composer's toolbar for choosing a date and an
// optional time. It starts on the current date and time, in the author's
// time zone. Clearing the time inserts the date alone. It sits inside the
// composer's form, so it can't be a form itself: its submit would post the reply.
export function DatePicker({ onInsert, onClose }: DatePickerProps) {
  const { t } = useAppTranslation('components/forum/composer/DatePicker.tsx')
  const ref = useRef<HTMLDivElement>(null)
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

  const insert = () => {
    if (date === '') {
      return
    }
    onInsert(buildTimeTag(date, time === '' ? null : time, timeZone))
  }

  return (
    <div
      ref={ref}
      role="group"
      className={styles.picker}
      onKeyDown={(event) => {
        if (event.key === 'Escape') {
          event.preventDefault()
          event.stopPropagation()
          onClose()
        } else if (
          event.key === 'Enter' &&
          event.target instanceof HTMLInputElement
        ) {
          // Enter in a field would submit the composer's form.
          event.preventDefault()
          event.stopPropagation()
          insert()
        }
      }}
      aria-label={t('insertDate')}
    >
      <div className={styles.fields}>
        <label className={styles.field}>
          <span>{t('date')}</span>
          <input
            type="date"
            value={date}
            required
            autoFocus
            onChange={(event) => setDate(event.target.value)}
          />
        </label>
        <label className={styles.field}>
          <span>{t('timeOptional')}</span>
          <input
            type="time"
            value={time}
            onChange={(event) => setTime(event.target.value)}
          />
        </label>
      </div>
      <p className={styles.hint}>{t('timeZoneHint', { timeZone })}</p>
      <div className={styles.buttons}>
        <button type="button" className="btn-default btn-xs" onClick={onClose}>
          {t('cancel')}
        </button>
        <button type="button" className="btn-primary btn-xs" onClick={insert}>
          {t('insert')}
        </button>
      </div>
    </div>
  )
}
