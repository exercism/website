import React from 'react'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { GraphicalIcon } from '../common/GraphicalIcon'
import { isApplePlatform } from './runTestsShortcut'

// The keys that run the tests (Ctrl/Cmd+Enter), drawn as a keyboard key.
// It is hidden from screen readers: the Run Tests button already announces
// the shortcut through aria-keyshortcuts, and this would only repeat it.
export const RunTestsShortcutKeys = ({
  className,
}: {
  className: string
}): JSX.Element => {
  const { t } = useAppTranslation('components/editor/RunTestsShortcutKeys.tsx')

  return (
    <span className={`c-shortcut-keys ${className}`} aria-hidden="true">
      <span className="--modifier">
        {isApplePlatform() ? t('modifierMac') : t('modifier')}
      </span>
      {/* An icon, not the ↵ character: that comes from a fallback font and
          sits lower than the modifier next to it. */}
      <GraphicalIcon icon="enter" />
    </span>
  )
}
