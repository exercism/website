import React from 'react'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import type { EmojiSuggestion } from '@/utils/forum/emoji'
import styles from './MentionMenu.module.css'

interface EmojiMenuProps {
  suggestions: EmojiSuggestion[]
  activeIndex: number
  position: { top: number; left: number }
  onChoose: (suggestion: EmojiSuggestion) => void
}

// Looks and works like MentionMenu, with each emoji or track icon beside its
// shortcode.
export function EmojiMenu({
  suggestions,
  activeIndex,
  position,
  onChoose,
}: EmojiMenuProps) {
  const { t } = useAppTranslation('components/forum/composer/EmojiMenu.tsx')
  if (suggestions.length === 0) {
    return null
  }
  return (
    <ul
      className={styles.menu}
      style={position}
      role="listbox"
      aria-label={t('label')}
    >
      {suggestions.map((suggestion, index) => (
        <li
          key={suggestion.shortcode}
          role="option"
          aria-selected={index === activeIndex}
        >
          <button
            type="button"
            className={`${styles.option} ${
              index === activeIndex ? styles.active : ''
            }`}
            // Choosing with the mouse must not move focus out of the editor.
            onMouseDown={(event) => {
              event.preventDefault()
              onChoose(suggestion)
            }}
          >
            {suggestion.kind === 'emoji' ? (
              <span className={styles.emoji} aria-hidden="true">
                {suggestion.emoji}
              </span>
            ) : (
              <img
                src={suggestion.iconUrl}
                alt=""
                className={styles.emoji}
                title={suggestion.title}
              />
            )}
            <span>:{suggestion.shortcode}:</span>
          </button>
        </li>
      ))}
    </ul>
  )
}
