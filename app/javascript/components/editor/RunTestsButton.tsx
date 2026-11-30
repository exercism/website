import React, { forwardRef } from 'react'
import { GraphicalIcon } from '../common/GraphicalIcon'
import { GenericTooltip } from '../misc/ExercismTippy'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { isApplePlatform, runTestsAriaKeyShortcuts } from './runTestsShortcut'
import { RunTestsShortcutKeys } from './RunTestsShortcutKeys'

type Props = {
  haveFilesChanged: boolean
  isProcessing: boolean
} & React.ButtonHTMLAttributes<HTMLButtonElement>

export const RunTestsButton = forwardRef<HTMLButtonElement, Props>(
  ({ haveFilesChanged, isProcessing, ...props }, ref) => {
    const { t } = useAppTranslation('components/editor/RunTestsButton.tsx')
    const isDisabled = !haveFilesChanged || isProcessing
    const shortcut = isApplePlatform()
      ? t('runTestsButton.shortcutMac')
      : t('runTestsButton.shortcut')

    return (
      <GenericTooltip
        content={
          isDisabled
            ? t('runTestsButton.youHaveNotMadeChanges')
            : t('runTestsButton.shortcutHint', { shortcut })
        }
      >
        <div className="run-tests-btn">
          <button
            type="button"
            className="btn-enhanced btn-s"
            disabled={isDisabled}
            aria-keyshortcuts={runTestsAriaKeyShortcuts()}
            ref={ref}
            {...props}
          >
            <GraphicalIcon icon="run-tests" />
            <span>{t('runTestsButton.runTests')}</span>
            <RunTestsShortcutKeys className="kb-shortcut" />
          </button>
        </div>
      </GenericTooltip>
    )
  }
)
