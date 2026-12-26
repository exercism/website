// i18n-namespace: components/editor/testComponents
import React from 'react'
import { useAppTranslation } from '@/i18n/useAppTranslation'

export const TestRunSummaryByStatusHeaderMessage = ({
  resultsPerTest,
  numFailedTests,
}: {
  resultsPerTest: boolean
  numFailedTests: number
}): JSX.Element => {
  const { t } = useAppTranslation('components/editor/testComponents')

  return resultsPerTest ? (
    <span>
      {t('testRunSummaryByStatusHeaderMessage.testFailure', {
        count: numFailedTests,
      })}
    </span>
  ) : (
    <span>{t('testRunSummaryByStatusHeaderMessage.testsFailed')}</span>
  )
}
