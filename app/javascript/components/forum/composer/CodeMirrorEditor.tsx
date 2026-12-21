import React, {
  useCallback,
  useEffect,
  useImperativeHandle,
  useMemo,
  useRef,
  useState,
  type Ref,
} from 'react'
import {
  Annotation,
  EditorState,
  Prec,
  RangeSetBuilder,
} from '@codemirror/state'
import {
  Decoration,
  type DecorationSet,
  drawSelection,
  EditorView,
  ViewPlugin,
  type ViewUpdate,
  keymap,
  placeholder as placeholderExtension,
} from '@codemirror/view'
import { defaultKeymap, history, historyKeymap } from '@codemirror/commands'
import {
  ensureSyntaxTree,
  syntaxHighlighting,
  syntaxTree,
} from '@codemirror/language'
import { markdown } from '@codemirror/lang-markdown'
import {
  FloatingPortal,
  autoUpdate,
  flip,
  offset,
  shift,
  size,
  useFloating,
  type MiddlewareState,
} from '@floating-ui/react'
import {
  autocompleteUsers,
  uploadImage,
  UploadRejectedError,
} from '@/utils/forum/api'
import { refusalMessage } from '@/utils/forum/errors'
import { onEditorFocusRequest } from '@/utils/forum/editor-focus'
import { reportError } from '@/utils/forum/report-error'
import type { ForumUser } from '@/components/forum/types'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { useForumTracks } from '@/hooks/forum/use-forum-tracks'
import {
  emojiSuggestions,
  findEmojiQuery,
  shortcodeInsert,
  type EmojiQuery,
  type EmojiSuggestion,
} from '@/utils/forum/emoji'
import {
  addQuote,
  completeMention,
  countLines,
  findDetailsBlock,
  findMentionQuery,
  findSpoiler,
  insertAt,
  insertCodeBlock,
  isLargePaste,
  toggleDetails,
  toggleLink,
  togglePrefix,
  toggleSpoiler,
  toggleWrap,
  unwrap,
  uploadPlaceholder,
  wrapInCodeBlock,
  type EditResult,
  type MentionQuery,
} from '@/utils/forum/markdown-editing'
import { DatePicker } from './DatePicker'
import { CloseIcon } from '../icons'
import problemStyles from './UploadProblem.module.css'
import { EmojiMenu } from './EmojiMenu'
import { MentionMenu } from './MentionMenu'
import { EditorBox, type EditorPreview } from './EditorBox'
import { EditorToolbar, type Format } from './EditorToolbar'
import { LargePasteModal, type PasteChoice } from './LargePasteModal'
import { markdownHighlight } from './markdown-highlight'
import styles from './CodeMirrorEditor.module.css'
import theme from '../layout/ForumTheme.module.css'

// The open menu's shortest: three options and its frame. Its frame is its
// padding and border, and its gap is the offset and padding around it.
const MENU_FRAME = 10
const MENU_MIN_HEIGHT = 3 * 34 + MENU_FRAME
const MENU_GAP = 12

const MENTION_DELAY_MS = 300

export interface MarkdownEditorHandle {
  insertQuote: (quote: { markdown: string }) => void
}

export interface MarkdownEditorProps {
  value: string
  onChange: (value: string) => void
  // Ctrl/Cmd+Enter.
  onSubmit: () => void
  placeholder?: string
  autoFocus?: boolean
  // What screen readers call the text box. Without it, the forum's own name.
  label?: string
  // Puts the preview in the editor's box.
  preview: EditorPreview
  // Null until the editor has loaded.
  handleRef?: Ref<MarkdownEditorHandle>
}

type Apply = (text: string, start: number, end: number) => EditResult

// What each format does to the text and the selection. Each one turns off
// again when it is already on, so a second click undoes the first.
const APPLY: Record<Format, Apply> = {
  bold: (t, s, e) => toggleWrap(t, s, e, '**'),
  italic: (t, s, e) => toggleWrap(t, s, e, '_'),
  code: (t, s, e) => toggleWrap(t, s, e, '`'),
  codeBlock: wrapInCodeBlock,
  link: toggleLink,
  quote: (t, s, e) => togglePrefix(t, s, e, '> '),
  list: (t, s, e) => togglePrefix(t, s, e, '- '),
  details: toggleDetails,
  spoiler: toggleSpoiler,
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

// Code isn't prose, so the browser's spellcheck skips inline code and code
// blocks.
const noSpellcheck = Decoration.mark({ attributes: { spellcheck: 'false' } })

function codeDecorations(view: EditorView): DecorationSet {
  const builder = new RangeSetBuilder<Decoration>()
  let last = -1
  for (const { from, to } of view.visibleRanges) {
    syntaxTree(view.state).iterate({
      from,
      to,
      enter: (node) => {
        if (node.name !== 'FencedCode' && node.name !== 'InlineCode') {
          return
        }
        if (node.from >= last) {
          builder.add(node.from, node.to, noSpellcheck)
          last = node.to
        }
        return false
      },
    })
  }
  return builder.finish()
}

const spellcheckOffInCode = ViewPlugin.fromClass(
  class {
    decorations: DecorationSet
    constructor(view: EditorView) {
      this.decorations = codeDecorations(view)
    }
    update(update: ViewUpdate) {
      if (update.docChanged || update.viewportChanged) {
        this.decorations = codeDecorations(update.view)
      }
    }
  },
  { decorations: (plugin) => plugin.decorations }
)

// A change that came from the value prop, not from typing, so it isn't sent
// back up through onChange.
const fromProps = Annotation.define<boolean>()

/**
 * The composer's markdown editor: CodeMirror, with markdown highlighting,
 * undo and redo, a formatting toolbar whose buttons turn formats on and off,
 * image upload (paste, drop or the image button), and autocomplete for
 * @-mentions and for :emoji: and :lang-<track>: shortcodes.
 * It is its own chunk, loaded by MarkdownEditor when a composer first opens.
 */
export default function CodeMirrorEditor({
  value,
  onChange,
  onSubmit,
  placeholder,
  autoFocus,
  label,
  preview,
  handleRef,
}: MarkdownEditorProps) {
  const { t } = useAppTranslation(
    'components/forum/composer/CodeMirrorEditor.tsx'
  )
  const hostRef = useRef<HTMLDivElement>(null)
  const viewRef = useRef<EditorView | null>(null)
  const fileInputRef = useRef<HTMLInputElement>(null)

  const [active, setActive] = useState<Format[]>([])
  const [mention, setMention] = useState<MentionQuery | null>(null)
  const [mentionUsers, setMentionUsers] = useState<ForumUser[]>([])
  const [activeMention, setActiveMention] = useState(0)
  const [emoji, setEmoji] = useState<EmojiQuery | null>(null)
  const [activeEmoji, setActiveEmoji] = useState(0)
  // The open menu sits under the "@" or the ":", or above it when there's no
  // room below inside the editor, so it doesn't hang over the dock's footer.
  // A long list is only as tall as the room inside the editor, and scrolls.
  // An editor too short for three options lets the menu use the window.
  // It renders outside the composer, so it never makes the composer scroll.
  const menuBoundary = ({ rects }: MiddlewareState) => {
    const host = hostRef.current
    if (!host) return 'clippingAncestors'
    const box = host.getBoundingClientRect()
    const caret = rects.reference
    const room = Math.max(
      box.bottom - (caret.y + caret.height),
      caret.y - box.top
    )
    return room - MENU_GAP >= MENU_MIN_HEIGHT ? host : 'clippingAncestors'
  }
  const { refs, floatingStyles } = useFloating({
    strategy: 'fixed',
    placement: 'bottom-start',
    middleware: [
      offset(4),
      flip((state) => ({ padding: 8, boundary: menuBoundary(state) })),
      size((state) => {
        const boundary = menuBoundary(state)
        // Over the page, it covers no more than five options' worth.
        const mostRows = boundary === 'clippingAncestors' ? 5 : Infinity
        return {
          padding: 8,
          boundary,
          apply({ availableHeight, elements }) {
            // Whole options only, so none shows cut in half.
            const row =
              elements.floating.querySelector('li')?.getBoundingClientRect()
                .height || 34
            const rows = Math.min(
              mostRows,
              Math.max(3, Math.floor((availableHeight - MENU_FRAME) / row))
            )
            elements.floating.style.setProperty(
              '--menu-max-height',
              `${rows * row + MENU_FRAME}px`
            )
          },
        }
      }),
      shift({ padding: 8 }),
    ],
    whileElementsMounted: autoUpdate,
  })
  const tracks = useForumTracks()
  const emojiFound = useMemo(
    () => (emoji ? emojiSuggestions(emoji.query, tracks ?? []) : []),
    [emoji, tracks]
  )
  // Where the date goes. The picker takes the focus, so the editor's
  // selection is kept from when it opened.
  const [dateSelection, setDateSelection] = useState<{
    start: number
    end: number
  } | null>(null)
  // A large paste waits here while the author chooses how to paste it.
  const [largePaste, setLargePaste] = useState<{
    text: string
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
    emoji,
    emojiFound,
    activeEmoji,
  })
  latest.current = {
    onChange,
    onSubmit,
    mention,
    mentionUsers,
    activeMention,
    emoji,
    emojiFound,
    activeEmoji,
  }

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

  useImperativeHandle(
    handleRef,
    () => ({
      insertQuote: ({ markdown }) => {
        const view = viewRef.current
        if (!view) {
          return
        }
        // The editor keeps its selection while the reader selects text in a
        // post. Text selected in the editor stays, with the quote after it.
        const text = view.state.doc.toString()
        const cursor = view.state.selection.main.to
        const result = addQuote(text, markdown, cursor)
        view.dispatch({
          changes: minimalChange(text, result.text),
          selection: { anchor: result.selectionEnd },
          userEvent: 'input.quote',
        })
        view.focus()
      },
    }),
    []
  )

  const runFormat = useCallback(
    (format: Format) => {
      const view = viewRef.current
      if (!view) {
        return false
      }
      const { from, to } = view.state.selection.main
      applyResult(
        removeFormat(view.state, format) ??
          APPLY[format](view.state.doc.toString(), from, to)
      )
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

  const chooseEmoji = useCallback(
    (suggestion: EmojiSuggestion) => {
      const view = viewRef.current
      const current = latest.current.emoji
      if (!view || !current) {
        return
      }
      applyResult(
        insertAt(
          view.state.doc.toString(),
          current.start,
          view.state.selection.main.head,
          shortcodeInsert(suggestion)
        )
      )
      setEmoji(null)
    },
    [applyResult]
  )

  // Arrow keys, Enter, Tab and Escape drive the emoji menu while it shows.
  const handleEmojiKey = useCallback(
    (event: KeyboardEvent): boolean => {
      const { emoji, emojiFound, activeEmoji } = latest.current
      if (!emoji || emojiFound.length === 0) {
        return false
      }
      if (event.key === 'ArrowDown' || event.key === 'ArrowUp') {
        const step = event.key === 'ArrowDown' ? 1 : -1
        setActiveEmoji(
          (index) => (index + step + emojiFound.length) % emojiFound.length
        )
      } else if (event.key === 'Enter' || event.key === 'Tab') {
        chooseEmoji(emojiFound[Math.min(activeEmoji, emojiFound.length - 1)])
      } else if (event.key === 'Escape') {
        event.stopPropagation()
        setEmoji(null)
      } else {
        return false
      }
      event.preventDefault()
      return true
    },
    [chooseEmoji]
  )

  // Arrow keys, Enter, Tab and Escape drive the mention menu while it shows.
  const handleMentionKey = useCallback(
    (event: KeyboardEvent): boolean => {
      const { mention, mentionUsers, activeMention } = latest.current
      if (!mention || mentionUsers.length === 0) {
        return handleEmojiKey(event)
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
    [chooseMention, handleEmojiKey]
  )

  // Why the last image didn't upload, under the toolbar for a moment, as long
  // as the forum's toasts last.
  const [uploadProblem, setUploadProblem] = useState<string | null>(null)
  const problemTimer = useRef<ReturnType<typeof setTimeout> | undefined>(
    undefined
  )
  const showUploadProblem = useCallback((message: string) => {
    setUploadProblem(message)
    clearTimeout(problemTimer.current)
    problemTimer.current = setTimeout(() => setUploadProblem(null), 4000)
  }, [])
  useEffect(() => () => clearTimeout(problemTimer.current), [])

  const uploadFiles = useCallback(
    (files: File[]) => {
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
              // The server's reason completes the sentence, such as
              // "must be a valid SVG image".
              showUploadProblem(
                t('upload.rejected', {
                  fileName: file.name,
                  reason: error.message,
                })
              )
              return
            }
            reportError(error)
            showUploadProblem(
              t('upload.failed', {
                fileName: file.name,
                reason: refusalMessage(error, t('upload.tryAgain')),
              })
            )
          })
      })
      return true
    },
    [t, showUploadProblem]
  )

  // A paste of many lines is probably code, so the author is asked whether to
  // put it in a code block. Pastes into a code block go straight in.
  const holdLargePaste = useCallback((event: ClipboardEvent) => {
    const view = viewRef.current
    const text = event.clipboardData?.getData('text/plain') ?? ''
    if (!view || !isLargePaste(text)) {
      return false
    }
    const { from, to } = view.state.selection.main
    if (enclosingNode(view.state, 'FencedCode', from, to)) {
      return false
    }
    event.preventDefault()
    setLargePaste({ text, start: from, end: to })
    return true
  }, [])

  const pasteLarge = (choice: PasteChoice) => {
    const view = viewRef.current
    if (!largePaste || !view) {
      return
    }
    setLargePaste(null)
    const doc = view.state.doc.toString()
    const start = Math.min(largePaste.start, doc.length)
    const end = Math.min(largePaste.end, doc.length)
    applyResult(
      choice === 'asIs'
        ? insertAt(doc, start, end, largePaste.text)
        : insertCodeBlock(doc, start, end, largePaste.text, {
            spoiler: choice === 'spoiler',
          })
    )
  }

  const cancelLargePaste = () => {
    setLargePaste(null)
    viewRef.current?.focus()
  }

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
                (uploadFiles([...(event.clipboardData?.files ?? [])]) &&
                  (event.preventDefault(), true)) ||
                holdLargePaste(event),
              drop: (event) =>
                uploadFiles([...(event.dataTransfer?.files ?? [])]) &&
                (event.preventDefault(), true),
              blur: () => {
                setMention(null)
                setEmoji(null)
              },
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
            'aria-label': label ?? t('contentLabel'),
            'aria-multiline': 'true',
            // CodeMirror leaves the browser's spellcheck off unless asked.
            spellcheck: 'true',
          }),
          spellcheckOffInCode,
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
              updateEmoji(update.view)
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
    const stopListening = onEditorFocusRequest(host, () => view.focus())
    return () => {
      stopListening()
      view.destroy()
      viewRef.current = null
    }
    // The editor is made once. Later values arrive through the effect below.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [])

  // A value from outside, such as an @mention moved to another post's author,
  // replaces the text. Typing never comes back here changed.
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
    // The last query's users would otherwise stay, and Enter would pick one.
    setMentionUsers([])
    if (!mention || mention.query.length === 0) {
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

  // A new query's first match is the one Enter picks.
  useEffect(() => setActiveEmoji(0), [emoji])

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
    if (found) {
      placeMenu(view, found.start)
    }
  }

  // Finds the :shortcode being typed outside code, and places the menu under
  // its ":".
  const updateEmoji = (view: EditorView) => {
    const cursor = view.state.selection.main
    const found =
      cursor.empty && !inCode(view.state, cursor.head)
        ? findEmojiQuery(view.state.doc.toString(), cursor.head)
        : null
    setEmoji((current) =>
      current?.start === found?.start && current?.query === found?.query
        ? current
        : found
    )
    if (found) {
      placeMenu(view, found.start)
    }
  }

  const placeMenu = (view: EditorView, start: number) => {
    refs.setPositionReference({
      getBoundingClientRect: () => {
        const coords = view.coordsAtPos(Math.min(start, view.state.doc.length))
        return coords
          ? new DOMRect(coords.left, coords.top, 0, coords.bottom - coords.top)
          : new DOMRect()
      },
      contextElement: view.contentDOM,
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
    const text = view.state.doc.toString()
    // A space keeps it apart from a word or tag straight before it.
    const before = text[dateSelection.start - 1]
    const spaced = before && !/\s/.test(before) ? ` ${html}` : html
    applyResult(insertAt(text, dateSelection.start, dateSelection.end, spaced))
    // Once the picker has gone and the box has grown, the date is scrolled
    // into view, however far down the text it went.
    requestAnimationFrame(() => {
      const current = viewRef.current
      if (current) {
        current.dispatch({
          effects: EditorView.scrollIntoView(
            current.state.selection.main.head,
            { y: 'center' }
          ),
        })
      }
    })
  }

  return (
    <EditorBox
      preview={preview}
      toolbar={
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
          {uploadProblem && (
            <p
              role="alert"
              className={problemStyles.problem}
              onClick={() => setUploadProblem(null)}
            >
              <span className={problemStyles.icon} aria-hidden>
                <CloseIcon />
              </span>
              {uploadProblem}
            </p>
          )}
        </EditorToolbar>
      }
    >
      <LargePasteModal
        open={largePaste !== null}
        lines={largePaste ? countLines(largePaste.text) : 0}
        onChoose={pasteLarge}
        onClose={cancelLargePaste}
      />
      <div className={styles.inputWrap}>
        <div ref={hostRef} className={styles.host} data-markdown-editor />
        {(mention || emoji) && (
          <FloatingPortal>
            <div
              ref={refs.setFloating}
              style={floatingStyles}
              className={`${styles.menuLayer} ${theme.theme}`}
            >
              {mention && (
                <MentionMenu
                  users={mentionUsers}
                  activeIndex={activeMention}
                  onChoose={chooseMention}
                />
              )}
              {emoji && (
                <EmojiMenu
                  suggestions={emojiFound}
                  activeIndex={activeEmoji}
                  onChoose={chooseEmoji}
                />
              )}
            </div>
          </FloatingPortal>
        )}
      </div>
    </EditorBox>
  )
}

// A format whose button shows as on is turned off by a click, wherever the
// cursor is inside it: in a bold word, in a link's URL. The syntax tree says
// where the format starts and ends, and which part of it is the text to keep.
// The markers each node keeps its text between.
const REMOVABLE: Partial<Record<Format, { node: string; mark: string }>> = {
  bold: { node: 'StrongEmphasis', mark: 'EmphasisMark' },
  italic: { node: 'Emphasis', mark: 'EmphasisMark' },
  code: { node: 'InlineCode', mark: 'CodeMark' },
  link: { node: 'Link', mark: 'LinkMark' },
  codeBlock: { node: 'FencedCode', mark: 'CodeMark' },
}

function removeFormat(state: EditorState, format: Format): EditResult | null {
  const removable = REMOVABLE[format]
  if (!removable) {
    return null
  }
  const { from, to } = state.selection.main
  const node = enclosingNode(state, removable.node, from, to)
  if (!node) {
    return null
  }
  // A code block keeps its code, without the fences and the language.
  const keep =
    format === 'codeBlock'
      ? node.getChild('CodeText') ?? { from: node.from, to: node.from }
      : keptBetweenMarks(node.getChildren(removable.mark))
  if (!keep) {
    return null
  }
  return unwrap(
    state.doc.toString(),
    { from: node.from, to: node.to },
    { from: keep.from, to: keep.to },
    from,
    to
  )
}

// The text between the first two markers: "**" and "**", or a link's "["
// and "]" (its URL comes after, and goes).
function keptBetweenMarks(marks: { from: number; to: number }[]) {
  if (marks.length < 2) {
    return null
  }
  return { from: marks[0].to, to: marks[1].from }
}

// The innermost node of that type holding the whole selection.
function enclosingNode(
  state: EditorState,
  name: string,
  from: number,
  to: number
) {
  const tree =
    ensureSyntaxTree(state, state.doc.length, 50) ?? syntaxTree(state)
  for (const side of [1, -1] as const) {
    for (
      let node: ReturnType<typeof tree.resolveInner> | null = tree.resolveInner(
        from,
        side
      );
      node;
      node = node.parent
    ) {
      if (node.name === name && node.from <= from && node.to >= to) {
        return node
      }
    }
  }
  return null
}

// Whether the cursor is in inline code or a code block, where a shortcode
// stays as it is written.
function inCode(state: EditorState, position: number): boolean {
  for (
    let node: ReturnType<ReturnType<typeof syntaxTree>['resolveInner']> | null =
      syntaxTree(state).resolveInner(position, -1);
    node;
    node = node.parent
  ) {
    if (CODE_NODES.includes(node.name)) {
      return true
    }
  }
  return false
}

const CODE_NODES = ['InlineCode', 'FencedCode', 'CodeBlock']

const SPOILER_MARKER = /^\[\/?spoiler\]$/i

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
    // Markdown reads [spoiler] and [/spoiler] as links with no address.
    if (
      format === 'link' &&
      SPOILER_MARKER.test(state.doc.sliceString(node.from, node.to))
    ) {
      continue
    }
    if (format) {
      found.add(format)
    }
  }
  // The parser sees <details> and </details> as separate blocks, so the
  // text says whether the cursor is between them.
  if (findDetailsBlock(state.doc.toString(), head, head)) {
    found.add('details')
  }
  // Markdown has no spoilers, so the text says whether the cursor is in one.
  if (findSpoiler(state.doc.toString(), head, head)) {
    found.add('spoiler')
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
