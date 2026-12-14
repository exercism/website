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
  SpoilerIcon,
} from '@/components/forum/icons'
import { useAppTranslation } from '@/i18n/useAppTranslation'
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
  | 'spoiler'

interface Tool {
  format: Format
  Icon: typeof BoldIcon
  shortcut?: string
}

// Inline formatting, then blocks. Image and Date insert things, so they come
// last, apart.
const GROUPS: Tool[][] = [
  [
    { format: 'bold', Icon: BoldIcon, shortcut: 'B' },
    { format: 'italic', Icon: ItalicIcon, shortcut: 'I' },
    { format: 'code', Icon: CodeIcon, shortcut: 'E' },
    { format: 'link', Icon: LinkIcon, shortcut: 'K' },
  ],
  [
    { format: 'quote', Icon: QuoteIcon },
    { format: 'list', Icon: ListIcon },
    { format: 'codeBlock', Icon: CodeBlockIcon },
    { format: 'details', Icon: DetailsIcon },
    { format: 'spoiler', Icon: SpoilerIcon },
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

export function EditorToolbar({
  active,
  onFormat,
  onImage,
  onDate,
  dateOpen,
  disabled = false,
  children,
}: EditorToolbarProps) {
  const { t } = useAppTranslation('components/forum/composer/EditorToolbar.tsx')
  const labels: Record<Format, string> = {
    bold: t('formats.bold'),
    italic: t('formats.italic'),
    code: t('formats.code'),
    link: t('formats.link'),
    quote: t('formats.quote'),
    list: t('formats.list'),
    codeBlock: t('formats.codeBlock'),
    details: t('formats.details'),
    spoiler: t('formats.spoiler'),
  }
  const titleFor = (format: Format, shortcut?: string) =>
    shortcut
      ? t('withShortcut', {
          label: labels[format],
          shortcut: isMac
            ? t('shortcuts.mac', { key: shortcut })
            : t('shortcuts.other', { key: shortcut }),
        })
      : labels[format]
  return (
    <div className={styles.toolbar} role="toolbar" aria-label={t('formatting')}>
      {GROUPS.map((group, idx) => (
        <div key={idx} className={styles.group}>
          {group.map(({ format, Icon, shortcut }) => (
            <button
              key={format}
              type="button"
              disabled={disabled}
              className={styles.button}
              aria-pressed={active.includes(format)}
              aria-label={labels[format]}
              title={titleFor(format, shortcut)}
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
          aria-label={t('image')}
          title={t('uploadImage')}
          onMouseDown={(event) => event.preventDefault()}
          onClick={onImage}
        >
          <ImageIcon className={styles.icon} />
        </button>
        <button
          type="button"
          disabled={disabled}
          className={styles.button}
          aria-label={t('date')}
          title={t('insertDate')}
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
