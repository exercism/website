import React, { useCallback, useEffect, useRef, useState } from 'react'
import toast from 'react-hot-toast'
import { Annotation, EditorState, Prec } from '@codemirror/state'
import {
  drawSelection,
  EditorView,
  keymap,
  placeholder as placeholderExtension,
} from '@codemirror/view'
import { defaultKeymap, history, historyKeymap } from '@codemirror/commands'
import { syntaxHighlighting, syntaxTree } from '@codemirror/language'
import { markdown } from '@codemirror/lang-markdown'
import {
  autocompleteUsers,
  uploadImage,
  UploadRejectedError,
} from '@/utils/forum/api'
import { reportError } from '@/utils/forum/report-error'
import type { ForumUser } from '@/components/forum/types'
import {
  completeMention,
  findMentionQuery,
  insertAt,
  toggleLink,
  togglePrefix,
  toggleWrap,
  uploadPlaceholder,
  wrapInDetails,
  type EditResult,
  type MentionQuery,
} from '@/utils/forum/markdown-editing'
import { DatePicker } from './DatePicker'
import { MentionMenu } from './MentionMenu'
import { EditorToolbar, type Format } from './EditorToolbar'
import { markdownHighlight } from './markdown-highlight'
import styles from './MarkdownEditor.module.css'

const MENTION_DELAY_MS = 300

export interface MarkdownEditorProps {
  value: string
  onChange: (value: string) => void
  // Ctrl/Cmd+Enter.
  onSubmit: () => void
  placeholder?: string
  autoFocus?: boolean
}

type Apply = (text: string, start: number, end: number) => EditResult

// What each format does to the text and the selection. Each one turns off
// again when it is already on, so a second click undoes the first.
const APPLY: Record<Format, Apply> = {
  bold: (t, s, e) => toggleWrap(t, s, e, '**'),
  italic: (t, s, e) => toggleWrap(t, s, e, '_'),
  code: (t, s, e) => toggleWrap(t, s, e, '`'),
  codeBlock: (t, s, e) => toggleWrap(t, s, e, '\n```\n', '\n```\n'),
  link: toggleLink,
  quote: (t, s, e) => togglePrefix(t, s, e, '> '),
  list: (t, s, e) => togglePrefix(t, s, e, '- '),
  details: wrapInDetails,
}

const SHORTCUTS: Partial<Record<Format, string>> = {
  bold: 'b',
  italic: 'i',
  code: 'e',
  link: 'k',
}

// The syntax tree's names for the formats a toolbar button can show as on.
const ACTIVE_NODES: Record<string, Format> = {
  StrongEmphasis: 'bold',
  Emphasis: 'italic',
  InlineCode: 'code',
  FencedCode: 'codeBlock',
  Link: 'link',
  BlockQuote: 'quote',
  BulletList: 'list',
}

// A change that came from the value prop, not from typing, so it isn't sent
// back up through onChange.
const fromProps = Annotation.define<boolean>()

/**
 * The composer's markdown editor: CodeMirror, with markdown highlighting,
 * undo and redo, a formatting toolbar whose buttons turn formats on and off,
 * image upload (paste, drop or the image button) and @-mention autocomplete.
 * It is its own chunk, loaded by MarkdownEditor when a composer first opens.
 */
export default function CodeMirrorEditor({
  value,
  onChange,
  onSubmit,
  placeholder,
  autoFocus,
}: MarkdownEditorProps) {
  const hostRef = useRef<HTMLDivElement>(null)
  const wrapRef = useRef<HTMLDivElement>(null)
  const viewRef = useRef<EditorView | null>(null)
  const fileInputRef = useRef<HTMLInputElement>(null)

  const [active, setActive] = useState<Format[]>([])
  const [mention, setMention] = useState<MentionQuery | null>(null)
  const [mentionUsers, setMentionUsers] = useState<ForumUser[]>([])
  const [activeMention, setActiveMention] = useState(0)
  const [mentionPosition, setMentionPosition] = useState({ top: 0, left: 0 })
  // Where the date goes. The picker takes the focus, so the editor's
  // selection is kept from when it opened.
  const [dateSelection, setDateSelection] = useState<{
    start: number
    end: number
  } | null>(null)

  // The editor is made once, so its handlers read the latest props and state
  // through this ref.
  const latest = useRef({
    onChange,
    onSubmit,
    mention,
    mentionUsers,
    activeMention,
  })
  latest.current = { onChange, onSubmit, mention, mentionUsers, activeMention }

  const applyResult = useCallback((result: EditResult) => {
    const view = viewRef.current
    if (!view) {
      return
    }
    view.dispatch({
      changes: minimalChange(view.state.doc.toString(), result.text),
      selection: { anchor: result.selectionStart, head: result.selectionEnd },
      scrollIntoView: true,
      userEvent: 'input.format',
    })
    view.focus()
  }, [])

  const runFormat = useCallback(
    (format: Format) => {
      const view = viewRef.current
      if (!view) {
        return false
      }
      const { from, to } = view.state.selection.main
      applyResult(APPLY[format](view.state.doc.toString(), from, to))
      return true
    },
    [applyResult]
  )

  const chooseMention = useCallback(
    (user: ForumUser) => {
      const view = viewRef.current
      const current = latest.current.mention
      if (!view || !current) {
        return
      }
      applyResult(
        completeMention(
          view.state.doc.toString(),
          current,
          view.state.selection.main.head,
          user.handle
        )
      )
      setMention(null)
    },
    [applyResult]
  )

  // Arrow keys, Enter, Tab and Escape drive the mention menu while it shows.
  const handleMentionKey = useCallback(
    (event: KeyboardEvent): boolean => {
      const { mention, mentionUsers, activeMention } = latest.current
      if (!mention || mentionUsers.length === 0) {
        return false
      }
      if (event.key === 'ArrowDown' || event.key === 'ArrowUp') {
        const step = event.key === 'ArrowDown' ? 1 : -1
        setActiveMention(
          (index) => (index + step + mentionUsers.length) % mentionUsers.length
        )
      } else if (event.key === 'Enter' || event.key === 'Tab') {
        chooseMention(mentionUsers[activeMention])
      } else if (event.key === 'Escape') {
        event.stopPropagation()
        setMention(null)
      } else {
        return false
      }
      event.preventDefault()
      return true
    },
    [chooseMention]
  )

  const uploadFiles = useCallback((files: File[]) => {
    const view = viewRef.current
    const images = files.filter((file) => file.type.startsWith('image/'))
    if (images.length === 0 || !view) {
      return false
    }
    images.forEach((file) => {
      const id = Math.random().toString(36).slice(2, 8)
      const placeholder = uploadPlaceholder(id, file.name)
      const { from, to } = view.state.selection.main
      // Images go on their own line.
      const atLineStart =
        from === 0 || view.state.sliceDoc(from - 1, from) === '\n'
      const insert = `${atLineStart ? '' : '\n'}${placeholder}\n`
      view.dispatch({
        changes: { from, to, insert },
        selection: { anchor: from + insert.length },
        userEvent: 'input.paste',
      })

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
  }, [])

  // Make the editor once.
  useEffect(() => {
    const host = hostRef.current
    if (!host) {
      return
    }
    const shortcuts = Object.entries(SHORTCUTS).map(([format, key]) => ({
      key: `Mod-${key}`,
      run: () => runFormat(format as Format),
    }))
    const view = new EditorView({
      parent: host,
      state: EditorState.create({
        doc: value,
        extensions: [
          Prec.highest(
            EditorView.domEventHandlers({
              keydown: (event) => handleMentionKey(event),
              paste: (event) =>
                uploadFiles([...(event.clipboardData?.files ?? [])]) &&
                (event.preventDefault(), true),
              drop: (event) =>
                uploadFiles([...(event.dataTransfer?.files ?? [])]) &&
                (event.preventDefault(), true),
              blur: () => setMention(null),
            })
          ),
          Prec.high(
            keymap.of([
              {
                key: 'Mod-Enter',
                run: () => {
                  latest.current.onSubmit()
                  return true
                },
              },
              ...shortcuts,
            ])
          ),
          history(),
          // CodeMirror draws the cursor and the selection itself, so they
          // look the same in every browser and the cursor is one line tall.
          drawSelection(),
          keymap.of([...defaultKeymap, ...historyKeymap]),
          // Lists and quotes carry on when Enter is pressed in them.
          markdown(),
          syntaxHighlighting(markdownHighlight),
          EditorView.lineWrapping,
          placeholderExtension(placeholder ?? ''),
          EditorView.contentAttributes.of({
            'aria-label': 'Post content (markdown)',
            'aria-multiline': 'true',
          }),
          EditorView.updateListener.of((update) => {
            if (
              update.docChanged &&
              !update.transactions.some((tr) => tr.annotation(fromProps))
            ) {
              latest.current.onChange(update.state.doc.toString())
            }
            if (update.docChanged || update.selectionSet) {
              const formats = activeFormats(update.state)
              setActive((current) =>
                current.join() === formats.join() ? current : formats
              )
              updateMention(update.view)
            }
          }),
        ],
      }),
    })
    viewRef.current = view
    if (autoFocus) {
      view.dispatch({ selection: { anchor: view.state.doc.length } })
      view.focus()
    }
    return () => {
      view.destroy()
      viewRef.current = null
    }
    // The editor is made once. Later values arrive through the effect below.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [])

  // A value from outside, such as a quote added to the reply or a draft that
  // loaded, replaces the text. Typing never comes back here changed.
  useEffect(() => {
    const view = viewRef.current
    if (!view) {
      return
    }
    const current = view.state.doc.toString()
    if (value !== current) {
      view.dispatch({
        changes: minimalChange(current, value),
        annotations: fromProps.of(true),
      })
    }
  }, [value])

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

  // Finds the @handle being typed, and places the menu under its "@".
  const updateMention = (view: EditorView) => {
    const cursor = view.state.selection.main
    const found = cursor.empty
      ? findMentionQuery(view.state.doc.toString(), cursor.head)
      : null
    setMention((current) =>
      current?.start === found?.start && current?.query === found?.query
        ? current
        : found
    )
    if (!found) {
      return
    }
    view.requestMeasure({
      read: () => {
        const coords = view.coordsAtPos(found.start)
        const wrap = wrapRef.current?.getBoundingClientRect()
        return coords && wrap
          ? { top: coords.bottom - wrap.top + 4, left: coords.left - wrap.left }
          : null
      },
      write: (position) => {
        if (position) {
          setMentionPosition(position)
        }
      },
    })
  }

  const replacePlaceholder = (placeholder: string, replacement: string) => {
    const view = viewRef.current
    if (!view) {
      return
    }
    const from = view.state.doc.toString().indexOf(placeholder)
    if (from === -1) {
      return
    }
    view.dispatch({
      changes: { from, to: from + placeholder.length, insert: replacement },
    })
  }

  const openDatePicker = () => {
    const view = viewRef.current
    if (!view) {
      return
    }
    const { from, to } = view.state.selection.main
    setDateSelection({ start: from, end: to })
  }

  const closeDatePicker = useCallback(() => {
    setDateSelection(null)
    viewRef.current?.focus()
  }, [])

  const insertDate = (html: string) => {
    const view = viewRef.current
    if (!dateSelection || !view) {
      return
    }
    setDateSelection(null)
    applyResult(
      insertAt(
        view.state.doc.toString(),
        dateSelection.start,
        dateSelection.end,
        html
      )
    )
  }

  return (
    <div className={styles.editor}>
      <EditorToolbar
        active={active}
        onFormat={runFormat}
        onImage={() => fileInputRef.current?.click()}
        onDate={dateSelection ? closeDatePicker : openDatePicker}
        dateOpen={dateSelection !== null}
      >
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
      </EditorToolbar>
      <div ref={wrapRef} className={styles.inputWrap}>
        <div ref={hostRef} className={styles.host} />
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

// The formats the cursor or selection is inside, for the toolbar to show.
function activeFormats(state: EditorState): Format[] {
  const found = new Set<Format>()
  const { head } = state.selection.main
  for (
    let node: ReturnType<ReturnType<typeof syntaxTree>['resolveInner']> | null =
      syntaxTree(state).resolveInner(head, -1);
    node;
    node = node.parent
  ) {
    const format = ACTIVE_NODES[node.name]
    if (format) {
      found.add(format)
    }
  }
  return [...found].sort()
}

// The smallest change that turns `before` into `after`, so undo restores just
// the part that changed and the view doesn't jump.
function minimalChange(before: string, after: string) {
  let start = 0
  while (
    start < before.length &&
    start < after.length &&
    before[start] === after[start]
  ) {
    start++
  }
  let end = 0
  while (
    end < before.length - start &&
    end < after.length - start &&
    before[before.length - 1 - end] === after[after.length - 1 - end]
  ) {
    end++
  }
  return {
    from: start,
    to: before.length - end,
    insert: after.slice(start, after.length - end),
  }
}
