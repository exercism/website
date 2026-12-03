import React, {
  useCallback,
  useEffect,
  useRef,
  useState,
  type ClipboardEvent,
  type DragEvent,
  type KeyboardEvent,
} from 'react'
import toast from 'react-hot-toast'
import {
  autocompleteUsers,
  uploadImage,
  UploadRejectedError,
} from '@/utils/forum/api'
import { reportError } from '@/utils/forum/report-error'
import type { ForumUser } from '@/components/forum/types'
import { getCaretCoordinates } from '@/utils/forum/caret-coordinates'
import {
  completeMention,
  findMentionQuery,
  insertAt,
  prefixLines,
  uploadPlaceholder,
  wrapInDetails,
  wrapSelection,
  type EditResult,
  type MentionQuery,
} from '@/utils/forum/markdown-editing'
import { CalendarIcon, ImageIcon } from '@/components/forum/icons'
import { DatePicker } from './DatePicker'
import { MentionMenu } from './MentionMenu'
import styles from './MarkdownEditor.module.css'

const MENTION_DELAY_MS = 300

interface MarkdownEditorProps {
  value: string
  onChange: (value: string) => void
  // Ctrl/Cmd+Enter.
  onSubmit: () => void
  placeholder?: string
  autoFocus?: boolean
}

interface ToolbarAction {
  label: string
  shortcut?: string
  apply: (text: string, start: number, end: number) => EditResult
}

const TOOLBAR: ToolbarAction[] = [
  {
    label: 'Bold',
    shortcut: 'b',
    apply: (t, s, e) => wrapSelection(t, s, e, '**'),
  },
  {
    label: 'Italic',
    shortcut: 'i',
    apply: (t, s, e) => wrapSelection(t, s, e, '_'),
  },
  {
    label: 'Code',
    shortcut: 'e',
    apply: (t, s, e) => wrapSelection(t, s, e, '`'),
  },
  {
    label: 'Code block',
    apply: (t, s, e) => wrapSelection(t, s, e, '\n```\n', '\n```\n'),
  },
  {
    label: 'Link',
    shortcut: 'k',
    apply: (t, s, e) => wrapSelection(t, s, e, '[', '](https://)'),
  },
  { label: 'Quote', apply: (t, s, e) => prefixLines(t, s, e, '> ') },
  { label: 'List', apply: (t, s, e) => prefixLines(t, s, e, '- ') },
  { label: 'Details', apply: wrapInDetails },
]

/**
 * A textarea for markdown, with a formatting toolbar, image upload (paste, drop
 * or the image button) and @-mention autocomplete.
 */
export function MarkdownEditor({
  value,
  onChange,
  onSubmit,
  placeholder,
  autoFocus,
}: MarkdownEditorProps) {
  const textareaRef = useRef<HTMLTextAreaElement>(null)
  const fileInputRef = useRef<HTMLInputElement>(null)
  const valueRef = useRef(value)
  valueRef.current = value

  const [mention, setMention] = useState<MentionQuery | null>(null)
  const [mentionUsers, setMentionUsers] = useState<ForumUser[]>([])
  const [activeMention, setActiveMention] = useState(0)
  const [mentionPosition, setMentionPosition] = useState({ top: 0, left: 0 })
  // Where the date goes. The picker takes the focus, so the textarea's
  // selection is kept from when it opened.
  const [dateSelection, setDateSelection] = useState<{
    start: number
    end: number
  } | null>(null)

  useEffect(() => {
    if (!mention || mention.query.length === 0) {
      setMentionUsers([])
      return
    }
    let cancelled = false
    const timer = setTimeout(() => {
      autocompleteUsers(mention.query)
        .then((users) => {
          if (!cancelled) {
            setMentionUsers(users.slice(0, 8))
            setActiveMention(0)
          }
        })
        .catch(reportError)
    }, MENTION_DELAY_MS)
    return () => {
      cancelled = true
      clearTimeout(timer)
    }
  }, [mention])

  const applyEdit = (result: EditResult) => {
    onChange(result.text)
    requestAnimationFrame(() => {
      const textarea = textareaRef.current
      if (textarea) {
        textarea.focus()
        textarea.setSelectionRange(result.selectionStart, result.selectionEnd)
      }
    })
  }

  const runAction = (action: ToolbarAction) => {
    const textarea = textareaRef.current
    if (!textarea) {
      return
    }
    applyEdit(
      action.apply(value, textarea.selectionStart, textarea.selectionEnd)
    )
  }

  const openDatePicker = () => {
    const textarea = textareaRef.current
    if (!textarea) {
      return
    }
    setDateSelection({
      start: textarea.selectionStart,
      end: textarea.selectionEnd,
    })
  }

  const closeDatePicker = useCallback(() => {
    setDateSelection(null)
    textareaRef.current?.focus()
  }, [])

  const insertDate = (html: string) => {
    if (!dateSelection) {
      return
    }
    setDateSelection(null)
    applyEdit(insertAt(value, dateSelection.start, dateSelection.end, html))
  }

  const updateMention = () => {
    const textarea = textareaRef.current
    if (!textarea) {
      return
    }
    const found = findMentionQuery(textarea.value, textarea.selectionStart)
    setMention(found)
    if (found) {
      const caret = getCaretCoordinates(textarea, found.start)
      setMentionPosition({
        top: textarea.offsetTop + caret.top + caret.height + 4,
        left: textarea.offsetLeft + caret.left,
      })
    }
  }

  const chooseMention = (user: ForumUser) => {
    const textarea = textareaRef.current
    if (!textarea || !mention) {
      return
    }
    applyEdit(
      completeMention(value, mention, textarea.selectionStart, user.handle)
    )
    setMention(null)
  }

  const handleKeyDown = (event: KeyboardEvent<HTMLTextAreaElement>) => {
    if (mention && mentionUsers.length > 0) {
      if (event.key === 'ArrowDown' || event.key === 'ArrowUp') {
        event.preventDefault()
        const step = event.key === 'ArrowDown' ? 1 : -1
        setActiveMention(
          (index) => (index + step + mentionUsers.length) % mentionUsers.length
        )
        return
      }
      if (event.key === 'Enter' || event.key === 'Tab') {
        event.preventDefault()
        chooseMention(mentionUsers[activeMention])
        return
      }
      if (event.key === 'Escape') {
        event.preventDefault()
        event.stopPropagation()
        setMention(null)
        return
      }
    }

    if ((event.metaKey || event.ctrlKey) && event.key === 'Enter') {
      event.preventDefault()
      onSubmit()
      return
    }
    if (event.metaKey || event.ctrlKey) {
      const action = TOOLBAR.find(
        (item) => item.shortcut === event.key.toLowerCase()
      )
      if (action) {
        event.preventDefault()
        runAction(action)
      }
    }
  }

  const uploadFiles = (files: File[]) => {
    const images = files.filter((file) => file.type.startsWith('image/'))
    const textarea = textareaRef.current
    if (images.length === 0 || !textarea) {
      return false
    }

    let start = textarea.selectionStart
    let end = textarea.selectionEnd
    images.forEach((file) => {
      const id = Math.random().toString(36).slice(2, 8)
      const placeholder = uploadPlaceholder(id, file.name)
      // Images go on their own line.
      const atLineStart = start === 0 || valueRef.current[start - 1] === '\n'
      const result = insertAt(
        valueRef.current,
        start,
        end,
        `${atLineStart ? '' : '\n'}${placeholder}\n`
      )
      valueRef.current = result.text
      onChange(result.text)
      start = end = result.selectionStart

      uploadImage(file)
        .then((upload) => replacePlaceholder(placeholder, upload.markdown))
        .catch((error: unknown) => {
          replacePlaceholder(placeholder, '')
          if (error instanceof UploadRejectedError) {
            toast.error(`We couldn't upload ${file.name}. It ${error.message}.`)
            return
          }
          reportError(error)
          toast.error(`We couldn't upload ${file.name}.`)
        })
    })
    return true
  }

  const replacePlaceholder = (placeholder: string, replacement: string) => {
    const next = valueRef.current.replace(placeholder, replacement)
    valueRef.current = next
    onChange(next)
  }

  const handlePaste = (event: ClipboardEvent<HTMLTextAreaElement>) => {
    if (uploadFiles([...event.clipboardData.files])) {
      event.preventDefault()
    }
  }

  const handleDrop = (event: DragEvent<HTMLTextAreaElement>) => {
    if (uploadFiles([...event.dataTransfer.files])) {
      event.preventDefault()
    }
  }

  return (
    <div className={styles.editor}>
      <div className={styles.toolbar} role="toolbar" aria-label="Formatting">
        {TOOLBAR.map((action) => (
          <button
            key={action.label}
            type="button"
            className={styles.toolButton}
            onClick={() => runAction(action)}
            title={
              action.shortcut
                ? `${action.label} (Ctrl+${action.shortcut.toUpperCase()})`
                : action.label
            }
          >
            {action.label}
          </button>
        ))}
        <button
          type="button"
          className={styles.toolButton}
          onClick={() => fileInputRef.current?.click()}
          title="Upload an image"
        >
          <ImageIcon className={styles.toolIcon} />
          Image
        </button>
        <button
          type="button"
          className={styles.toolButton}
          onClick={dateSelection ? closeDatePicker : openDatePicker}
          data-date-picker-toggle
          title="Insert a date, shown in each reader's time zone"
          aria-expanded={dateSelection !== null}
        >
          <CalendarIcon className={styles.toolIcon} />
          Date
        </button>
        <input
          ref={fileInputRef}
          type="file"
          accept="image/*"
          multiple
          hidden
          onChange={(event) => {
            uploadFiles([...(event.target.files ?? [])])
            event.target.value = ''
          }}
        />
        {dateSelection && (
          <DatePicker onInsert={insertDate} onClose={closeDatePicker} />
        )}
      </div>
      <div className={styles.inputWrap}>
        <textarea
          ref={textareaRef}
          className={styles.textarea}
          value={value}
          placeholder={placeholder}
          autoFocus={autoFocus}
          aria-label="Post content (markdown)"
          onChange={(event) => {
            onChange(event.target.value)
            updateMention()
          }}
          onKeyDown={handleKeyDown}
          onClick={updateMention}
          onKeyUp={(event) => {
            if (event.key === 'ArrowLeft' || event.key === 'ArrowRight') {
              updateMention()
            }
          }}
          onBlur={() => setMention(null)}
          onPaste={handlePaste}
          onDrop={handleDrop}
        />
        {mention && (
          <MentionMenu
            users={mentionUsers}
            activeIndex={activeMention}
            position={mentionPosition}
            onChoose={chooseMention}
          />
        )}
      </div>
    </div>
  )
}
