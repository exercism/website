import React from 'react'
import { useAppTranslation } from '@/i18n/useAppTranslation'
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
      <EnterKey />
    </span>
  )
}

// The return arrow (↵) as a drawing: as a text character it comes from a
// fallback font and sits lower than the modifier next to it.
const EnterKey = () => (
  <svg
    viewBox="0 0 16 16"
    fill="none"
    stroke="currentColor"
    strokeWidth="1.75"
    strokeLinecap="round"
    strokeLinejoin="round"
  >
    <path d="M13 3v5.5a1.5 1.5 0 0 1-1.5 1.5H3" />
    <path d="M6 7 3 10l3 3" />
  </svg>
)
