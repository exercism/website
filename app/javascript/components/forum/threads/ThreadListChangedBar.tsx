import React from 'react'
import { formatCount } from '@/utils/forum/format'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import styles from './ThreadListChangedBar.module.css'

// Shown while the list on screen is behind the server's (see useHeldThreads).
// The count is 0 when threads only left the list or changed places.
export function ThreadListChangedBar({
  count,
  onShow,
}: {
  count: number
  onShow: () => void
}): React.JSX.Element {
  const { t } = useAppTranslation(
    'components/forum/threads/ThreadListChangedBar.tsx'
  )

  return (
    <div className={styles.bar}>
      <p className={styles.text} role="status">
        {count === 0
          ? t('listChanged')
          : t('changedThreads', {
              count,
              formattedCount: formatCount(count),
            })}
      </p>
      <button
        type="button"
        className="btn-primary btn-s"
        data-shortcut="show-new"
        onClick={onShow}
      >
        {t('show')}
      </button>
    </div>
  )
}
