import React, {
  useEffect,
  useLayoutEffect,
  useMemo,
  useState,
  type KeyboardEvent,
  type MouseEvent,
} from 'react'
import { ActionTip } from '../common/ActionTip'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { useHighlighting } from '@/hooks/use-syntax-highlighting'
import {
  addCodeHeads,
  handleCodeCopyClick,
  type CodeBlockClasses,
} from '@/utils/forum/code-blocks'
import {
  handleFootnoteClick,
  highlightFootnoteInUrl,
  type FootnoteClasses,
} from '@/utils/forum/footnotes'
import { unlinkedMentionAt } from '@/utils/forum/mentions'
import { localizeTimes } from '@/utils/forum/local-time'
import { drawMath, type MathClasses } from '@/utils/forum/math'
import { pageLocale } from '@/utils/page-locale'
import {
  drawDiagrams,
  findDiagramSources,
  handleDiagramToggleClick,
  watchDiagramTheme,
  type DiagramClasses,
} from '@/utils/forum/mermaid-diagrams'
import {
  decorateQuotes,
  handleQuoteClick,
  type QuoteClasses,
} from '@/utils/forum/post-quotes'
import {
  addSpoilerSummaries,
  handleSpoilerClick,
  handleSpoilerKey,
  hiddenSpoilerAt,
  labelSpoilers,
} from '@/utils/forum/spoilers'
import {
  addTableSorting,
  handleTableSortClick,
  type SortableTableClasses,
} from '@/utils/forum/sortable-tables'
import styles from './MarkdownContent.module.css'

interface HoveredTip {
  element: HTMLElement
  label: string
  // A spoiler can be large, so its tooltip sits just above the pointer.
  followCursor?: boolean
  className?: string
}

interface MarkdownContentProps {
  html: string
  // The thread's answer. Quotes of it are marked, so they are redrawn when it
  // changes.
  answerNumber?: number
}

// The server renders the HTML from the post's markdown. The browser colours
// its code blocks, shows its dates and times in the reader's time zone, and
// links its quotes to the posts they came from. The server can't know that time
// zone, so it renders the UTC text, and the rewrite happens in an effect, after
// hydration. KaTeX draws the math in the same way. It runs before the browser
// paints, so once KaTeX has loaded, the composer's preview doesn't flash the
// TeX on each keystroke. Mermaid diagrams are drawn the same way, as they need
// a browser to measure their text. A spoiler stays blurred until it is clicked.
// Clicking a table's heading sorts the table by that column. Hovering over an
// @mention with no link says that the user was still notified.
export function MarkdownContent({ html, answerNumber }: MarkdownContentProps) {
  const ref = useHighlighting<HTMLDivElement>(html)

  useEffect(() => {
    if (ref.current) {
      localizeTimes(ref.current, pageLocale())
    }
  }, [ref, html])

  useLayoutEffect(
    () =>
      ref.current ? drawMath(ref.current, styles as MathClasses) : undefined,
    [ref, html]
  )

  useLayoutEffect(() => {
    const root = ref.current
    if (!root || findDiagramSources(root).length === 0) {
      return
    }
    const classes = styles as DiagramClasses
    let cancel = drawDiagrams(root, classes)
    const stopWatching = watchDiagramTheme(() => {
      cancel()
      cancel = drawDiagrams(root, classes)
    })
    return () => {
      cancel()
      stopWatching()
    }
  }, [ref, html])

  useEffect(() => {
    if (ref.current) {
      decorateQuotes(ref.current, styles as QuoteClasses)
    }
  }, [ref, html, answerNumber])

  useEffect(() => {
    if (ref.current) {
      highlightFootnoteInUrl(ref.current, styles as FootnoteClasses)
    }
  }, [ref])

  const content = useMemo(
    () =>
      labelSpoilers(
        addTableSorting(
          addCodeHeads(addSpoilerSummaries(html), styles as CodeBlockClasses),
          styles as SortableTableClasses
        )
      ),
    [html]
  )

  // The hidden spoiler or unlinked mention under the pointer, which the site's
  // tooltip points at.
  const { t } = useAppTranslation([
    'utils/forum/spoilers.ts',
    'utils/forum/mentions.ts',
  ])
  const [hoveredTip, setHoveredTip] = useState<HoveredTip | null>(null)

  const tipAt = (target: EventTarget | null): HoveredTip | null => {
    const spoiler = hiddenSpoilerAt(target)
    if (spoiler) {
      return {
        element: spoiler,
        label: t('utils/forum/spoilers.ts:clickToReveal'),
        followCursor: true,
      }
    }
    const mention = unlinkedMentionAt(target)
    if (mention) {
      return {
        element: mention.element,
        label: t('utils/forum/mentions.ts:unlinkedMention', {
          handle: mention.handle,
        }),
        className: styles.mentionTip,
      }
    }
    return null
  }

  // Keep the same tooltip while the pointer moves within its element.
  const handleMouseOver = (event: MouseEvent) => {
    const tip = tipAt(event.target)
    setHoveredTip((current) =>
      current && tip && current.element === tip.element ? current : tip
    )
  }

  const handleClick = (event: MouseEvent) => {
    // The first click on a spoiler only reveals it, so a link or a quote
    // inside it isn't followed by accident.
    if (handleSpoilerClick(event.target)) {
      event.preventDefault()
      event.stopPropagation()
      setHoveredTip(null)
      return
    }
    handleCodeCopyClick(event.target, styles as CodeBlockClasses)
    handleDiagramToggleClick(event.target)
    handleTableSortClick(event.target)
    handleQuoteClick(event)
    if (ref.current) {
      handleFootnoteClick(event, ref.current, styles as FootnoteClasses)
    }
  }

  const handleKeyDown = (event: KeyboardEvent) => handleSpoilerKey(event)

  return (
    // The keyboard uses the buttons in the quotes, code blocks and table
    // headings, and the spoilers, which are buttons until they are revealed.
    <>
      <div
        ref={ref}
        className={`c-textual-content --base ${styles.content}`}
        onClick={handleClick}
        onKeyDown={handleKeyDown}
        onMouseOver={handleMouseOver}
        onMouseLeave={() => setHoveredTip(null)}
        dangerouslySetInnerHTML={{ __html: content }}
      />
      {hoveredTip ? (
        <ActionTip
          label={hoveredTip.label}
          reference={hoveredTip.element}
          className={hoveredTip.className}
          open
          followCursor={hoveredTip.followCursor}
        />
      ) : null}
    </>
  )
}
