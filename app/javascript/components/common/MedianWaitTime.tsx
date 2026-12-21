import React from 'react'
import {
  durationFromSeconds,
  durationTimeElementFromSeconds,
} from '../../utils/time'
import { useAppTranslation } from '@/i18n/useAppTranslation'

type MedianWaitTimeProps = {
  seconds?: number
}

export function MedianWaitTime({ seconds }: MedianWaitTimeProps) {
  const { t } = useAppTranslation('components/common/MedianWaitTime.tsx')

  if (seconds === undefined || seconds === null) {
    return null
  }

  const medianWaitTime = durationFromSeconds(seconds)

  return (
    <div>
      {t('medianWaitTime.avgWaitTime')}
      <time
        dateTime={durationTimeElementFromSeconds(seconds)}
        title={t('medianWaitTime.title', { duration: medianWaitTime })}
      >
        {medianWaitTime}
      </time>
    </div>
  )
}
