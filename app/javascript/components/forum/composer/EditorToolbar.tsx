import React, { type ReactNode } from 'react'
import {
  BoldIcon,
  CalendarIcon,
  CodeBlockIcon,
  CodeIcon,
  DetailsIcon,
  ImageIcon,
  ItalicIcon,
  LinkIcon,
  ListIcon,
  QuoteIcon,
} from '@/components/forum/icons'
import styles from './EditorToolbar.module.css'

export type Format =
  | 'bold'
  | 'italic'
  | 'code'
  | 'codeBlock'
  | 'link'
  | 'quote'
  | 'list'
  | 'details'

interface Tool {
  format: Format
  label: string
  Icon: typeof BoldIcon
  shortcut?: string
}

// Inline formatting, then blocks. Image and Date insert things, so they come
// last, apart.
const GROUPS: Tool[][] = [
  [
    { format: 'bold', label: 'Bold', Icon: BoldIcon, shortcut: 'B' },
    { format: 'italic', label: 'Italic', Icon: ItalicIcon, shortcut: 'I' },
    { format: 'code', label: 'Code', Icon: CodeIcon, shortcut: 'E' },
    { format: 'link', label: 'Link', Icon: LinkIcon, shortcut: 'K' },
  ],
  [
    { format: 'quote', label: 'Quote', Icon: QuoteIcon },
    { format: 'list', label: 'List', Icon: ListIcon },
    { format: 'codeBlock', label: 'Code block', Icon: CodeBlockIcon },
    { format: 'details', label: 'Details', Icon: DetailsIcon },
  ],
]

interface EditorToolbarProps {
  // The formats the cursor is inside, shown pressed.
  active: Format[]
  onFormat: (format: Format) => void
  onImage: () => void
  onDate: () => void
  dateOpen: boolean
  // While the editor loads, the tools show but do nothing.
  disabled?: boolean
  // The file input and the date picker, which open from here.
  children?: ReactNode
}

const isMac =
  typeof navigator !== 'undefined' && /Mac|iPhone|iPad/.test(navigator.platform)

function shortcutLabel(key: string) {
  return isMac ? `⌘${key}` : `Ctrl+${key}`
}

export function EditorToolbar({
  active,
  onFormat,
  onImage,
  onDate,
  dateOpen,
  disabled = false,
  children,
}: EditorToolbarProps) {
  return (
    <div className={styles.toolbar} role="toolbar" aria-label="Formatting">
      {GROUPS.map((group, idx) => (
        <div key={idx} className={styles.group}>
          {group.map(({ format, label, Icon, shortcut }) => (
            <button
              key={format}
              type="button"
              disabled={disabled}
              className={styles.button}
              aria-pressed={active.includes(format)}
              aria-label={label}
              title={shortcut ? `${label} (${shortcutLabel(shortcut)})` : label}
              // Keeps the editor's selection, which a click would clear.
              onMouseDown={(event) => event.preventDefault()}
              onClick={() => onFormat(format)}
            >
              <Icon className={styles.icon} />
            </button>
          ))}
        </div>
      ))}
      <div className={styles.group}>
        <button
          type="button"
          disabled={disabled}
          className={styles.button}
          aria-label="Image"
          title="Upload an image"
          onMouseDown={(event) => event.preventDefault()}
          onClick={onImage}
        >
          <ImageIcon className={styles.icon} />
        </button>
        <button
          type="button"
          disabled={disabled}
          className={styles.button}
          aria-label="Date"
          title="Insert a date, shown in each reader's time zone"
          aria-expanded={dateOpen}
          data-date-picker-toggle
          onClick={onDate}
        >
          <CalendarIcon className={styles.icon} />
        </button>
      </div>
      {children}
    </div>
  )
}
