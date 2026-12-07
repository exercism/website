import React, {
  useEffect,
  useLayoutEffect,
  useMemo,
  type MouseEvent,
} from 'react'
import { useHighlighting } from '@/hooks/use-syntax-highlighting'
import {
  addCodeHeads,
  handleCodeCopyClick,
  type CodeBlockClasses,
} from '@/utils/forum/code-blocks'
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
import styles from './MarkdownContent.module.css'

interface MarkdownContentProps {
  html: string
  // The thread's answer. Quotes of it are marked, so they are redrawn when it
  // changes.
  answerNumber?: number
  // How long a new Mermaid diagram waits before it is drawn. The composer's
  // preview waits for a pause in typing.
  diagramDelayMs?: number
}

// The server renders the HTML from the post's markdown. The browser colours
// its code blocks, shows its dates and times in the reader's time zone, and
// links its quotes to the posts they came from. The server can't know that time
// zone, so it renders the UTC text, and the rewrite happens in an effect, after
// hydration. KaTeX draws the math in the same way. It runs before the browser
// paints, so once KaTeX has loaded, the composer's preview doesn't flash the
// TeX on each keystroke. Mermaid diagrams are drawn in an effect too, as they
// need a browser to measure their text.
export function MarkdownContent({
  html,
  answerNumber,
  diagramDelayMs = 0,
}: MarkdownContentProps) {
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

  useEffect(() => {
    const root = ref.current
    if (!root || findDiagramSources(root).length === 0) {
      return
    }
    const classes = styles as DiagramClasses
    let cancel = drawDiagrams(root, classes, { delayMs: diagramDelayMs })
    const stopWatching = watchDiagramTheme(() => {
      cancel()
      cancel = drawDiagrams(root, classes)
    })
    return () => {
      cancel()
      stopWatching()
    }
  }, [ref, html, diagramDelayMs])

  useEffect(() => {
    if (ref.current) {
      decorateQuotes(ref.current, styles as QuoteClasses)
    }
  }, [ref, html, answerNumber])

  const content = useMemo(
    () => addCodeHeads(html, styles as CodeBlockClasses),
    [html]
  )

  const handleClick = (event: MouseEvent) => {
    handleCodeCopyClick(event.target, styles as CodeBlockClasses)
    handleDiagramToggleClick(event.target)
    handleQuoteClick(event)
  }

  return (
    // The keyboard uses the buttons in the quotes and code blocks.
    <div
      ref={ref}
      className={`c-textual-content --base ${styles.content}`}
      onClick={handleClick}
      dangerouslySetInnerHTML={{ __html: content }}
    />
  )
}
