import React, { useState, type KeyboardEvent } from 'react'
import styles from './TagInput.module.css'

const MAX_TAGS = 5

interface TagInputProps {
  value: string[]
  onChange: (tags: string[]) => void
  // Existing tags offered as suggestions.
  suggestions: string[]
}

export function TagInput({ value, onChange, suggestions }: TagInputProps) {
  const [input, setInput] = useState('')

  const addTag = (raw: string) => {
    const tag = normaliseTag(raw)
    if (tag && !value.includes(tag) && value.length < MAX_TAGS) {
      onChange([...value, tag])
    }
    setInput('')
  }

  const handleKeyDown = (event: KeyboardEvent<HTMLInputElement>) => {
    if (event.key === 'Enter' || event.key === ',') {
      event.preventDefault()
      addTag(input)
    } else if (event.key === 'Backspace' && input === '' && value.length > 0) {
      onChange(value.slice(0, -1))
    }
  }

  return (
    <div className={styles.field}>
      <div className={styles.box}>
        {value.map((tag) => (
          <span key={tag} className={styles.tag}>
            {tag}
            <button
              type="button"
              aria-label={`Remove ${tag}`}
              className={styles.remove}
              onClick={() => onChange(value.filter((t) => t !== tag))}
            >
              ×
            </button>
          </span>
        ))}
        {value.length < MAX_TAGS && (
          <input
            id="composer-tags"
            className={styles.input}
            value={input}
            list="composer-tag-suggestions"
            placeholder={value.length === 0 ? 'Add up to 5 tags' : ''}
            onChange={(event) => setInput(event.target.value)}
            onKeyDown={handleKeyDown}
            onBlur={() => input && addTag(input)}
          />
        )}
      </div>
      <datalist id="composer-tag-suggestions">
        {suggestions
          .filter((tag) => !value.includes(tag))
          .map((tag) => (
            <option key={tag} value={tag} />
          ))}
      </datalist>
    </div>
  )
}

function normaliseTag(raw: string): string {
  return raw
    .trim()
    .toLowerCase()
    .replace(/\s+/g, '-')
    .replace(/[^a-z0-9+#.-]/g, '')
}
