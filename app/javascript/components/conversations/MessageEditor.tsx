import React, { useLayoutEffect, useRef } from 'react'
import styles from './Conversations.module.css'

type Props = {
  id: string
  label: string
  value: string
  placeholder: string
  disabled?: boolean
  autoFocus?: boolean
  // How many lines it starts with.
  rows?: number
  onChange: (value: string) => void
  // Ctrl+Enter or Cmd+Enter runs this, as the form's submit button does.
  onSubmit: () => void
}

// The box for writing a message in Markdown. It is a plain textarea, with no
// toolbar and no preview, that grows with its text.
export function MessageEditor({
  id,
  label,
  value,
  placeholder,
  disabled = false,
  autoFocus = false,
  rows = 3,
  onChange,
  onSubmit,
}: Props): JSX.Element {
  const textarea = useRef<HTMLTextAreaElement>(null)

  useLayoutEffect(() => {
    const element = textarea.current
    if (!element) return

    element.style.height = 'auto'
    element.style.height = `${element.scrollHeight}px`
  }, [value])

  const handleKeyDown = (event: React.KeyboardEvent<HTMLTextAreaElement>) => {
    if (event.key !== 'Enter' || !(event.ctrlKey || event.metaKey)) return

    event.preventDefault()
    onSubmit()
  }

  return (
    <>
      <label htmlFor={id} className="sr-only">
        {label}
      </label>
      <textarea
        id={id}
        ref={textarea}
        className={styles.editor}
        value={value}
        placeholder={placeholder}
        disabled={disabled}
        autoFocus={autoFocus}
        rows={rows}
        onChange={(event) => onChange(event.target.value)}
        onKeyDown={handleKeyDown}
      />
    </>
  )
}
