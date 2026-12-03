// i18n-namespace: components/editor/EditorSheetStatus.tsx
import React from 'react'
import { GraphicalIcon } from '../common/GraphicalIcon'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { EditorStatus } from './useEditorStatus'
import { TestRunStatus, TestStatus, type TestRun } from './types'

type Tone = 'neutral' | 'busy' | 'pass' | 'fail'

// One line on where the code stands, shown in the editor sheet's status bar
// on phones: it is the only part of the results that stays visible while the
// learner types. Tapping it opens the panel with the details.
export const EditorSheetStatus = ({
  status,
  error,
  testRun,
  isProcessing,
  haveFilesChanged,
  onClick,
}: {
  status: EditorStatus
  error?: string
  testRun?: TestRun | null
  isProcessing: boolean
  haveFilesChanged: boolean
  onClick: () => void
}): JSX.Element => {
  const { t } = useAppTranslation('components/editor/EditorSheetStatus.tsx')

  let tone: Tone = 'neutral'
  let title: string
  let detail: string

  if (
    status === EditorStatus.CREATE_SUBMISSION_FAILED ||
    status === EditorStatus.REVERT_FAILED
  ) {
    tone = 'fail'
    title = t('editorSheetStatus.somethingWentWrong')
    detail = error || t('editorSheetStatus.tryAgain')
  } else if (status === EditorStatus.REVERTING) {
    tone = 'busy'
    title = t('editorSheetStatus.revertingFiles')
    detail = t('editorSheetStatus.thisTakesAMoment')
  } else if (status === EditorStatus.CREATING_ITERATION) {
    tone = 'busy'
    title = t('editorSheetStatus.submitting')
    detail = t('editorSheetStatus.thisTakesAMoment')
  } else if (isProcessing || testRun?.status === TestRunStatus.QUEUED) {
    tone = 'busy'
    title = t('editorSheetStatus.runningTests')
    detail = t('editorSheetStatus.thisTakesAFewSeconds')
  } else if (!testRun) {
    title = t('editorSheetStatus.testsNotRunYet')
    detail = t('editorSheetStatus.runThemToCheckYourCode')
  } else {
    switch (testRun.status) {
      case TestRunStatus.PASS:
        tone = 'pass'
        title = t('editorSheetStatus.allTestsPassed')
        detail = haveFilesChanged
          ? t('editorSheetStatus.codeChangedSince')
          : t('editorSheetStatus.readyToSubmit')
        break
      case TestRunStatus.FAIL: {
        tone = 'fail'
        const failed = testRun.tests.filter(
          (test) => test.status !== TestStatus.PASS
        ).length
        title =
          failed > 0
            ? t('editorSheetStatus.testsFailing', {
                count: failed,
                total: testRun.tests.length,
              })
            : t('editorSheetStatus.testsFailed')
        detail = t('editorSheetStatus.tapToSeeWhy')
        break
      }
      case TestRunStatus.ERROR:
        tone = 'fail'
        title = t('editorSheetStatus.codeDidNotRun')
        detail = t('editorSheetStatus.tapToSeeTheError')
        break
      case TestRunStatus.TIMEOUT:
        tone = 'fail'
        title = t('editorSheetStatus.testsTimedOut')
        detail = t('editorSheetStatus.tapForDetails')
        break
      case TestRunStatus.CANCELLED:
        title = t('editorSheetStatus.testRunCancelled')
        detail = t('editorSheetStatus.runThemToCheckYourCode')
        break
      default:
        tone = 'fail'
        title = t('editorSheetStatus.testsCouldNotRun')
        detail = t('editorSheetStatus.tryAgain')
    }
  }

  const icon = {
    neutral: 'run-tests',
    busy: null,
    pass: 'completed-check-circle',
    fail: 'failed-cross-circle',
  }[tone]

  return (
    <button
      type="button"
      className={`c-editor-sheet-status --${tone}`}
      onClick={onClick}
      aria-live="polite"
    >
      {icon ? (
        <GraphicalIcon icon={icon} className="--icon" />
      ) : (
        <span className="--spinner" aria-hidden="true" />
      )}
      <span className="--text">
        <strong>{title}</strong>
        <span>{detail}</span>
      </span>
    </button>
  )
}
