import React, { useEffect, useRef } from 'react'
import $ from 'jquery'
import Story from '@exercism/twine2-story-format/src/story'

declare global {
  interface Window {
    story: Story
  }
}

export default ({ html }: { html: string }): JSX.Element => {
  const hasRun = useRef(false)
  const containerRef = useRef<HTMLDivElement>(null)
  const scrollToTop = () => {
    window.scrollTo({ top: 0 })
  }
  useEffect(() => {
    if (!hasRun.current && containerRef.current) {
      // Look up the story inside this component, so the story is found even
      // if the page has changed (for example after a Turbo visit) by the time
      // this lazily loaded component mounts.
      const $container = $(containerRef.current)
      const story = new Story($container.find('tw-storydata'))

      if (story.passage(story.startPassage)) {
        window.story = story
        story.start($container.find('#main'))

        $(window).on('shown.sm.passage', scrollToTop)
      }
    }
    hasRun.current = true

    return () => {
      $(window).off('shown.sm.passage', scrollToTop)
      $(window).off('popstate')
      $(window).off('hashchange')
    }
  }, [])

  return (
    <div
      ref={containerRef}
      className="c-cli-walkthrough"
      dangerouslySetInnerHTML={{ __html: html }}
    />
  )
}
