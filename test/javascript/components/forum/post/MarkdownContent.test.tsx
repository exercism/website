/* eslint-disable testing-library/no-node-access -- Footnotes are found by their ids, as the browser finds them. */
import React from 'react'
import { fireEvent, render, screen } from '@testing-library/react'
import { MarkdownContent } from '@/components/forum/post/MarkdownContent'

// As Markdown::ParseForForum renders a post with a footnote.
const FOOTNOTE_HTML =
  '<p>Text<sup><a href="#user-content-ab12cd34-fn-1" id="user-content-ab12cd34-fnref-1">1</a></sup>.</p>\n' +
  '<section>\n<ol>\n<li id="user-content-ab12cd34-fn-1">\n' +
  '<p>A note. <a href="#user-content-ab12cd34-fnref-1">↩︎</a></p>\n' +
  '</li>\n</ol>\n</section>'

describe('MarkdownContent', () => {
  it("shows the site's tooltip on a hidden spoiler, until it is revealed", async () => {
    render(
      <MarkdownContent html='<p><span class="spoiler" role="button" tabindex="0">42</span></p>' />
    )
    const spoiler = screen.getByRole('button', { name: 'Reveal spoiler' })

    fireEvent.mouseOver(spoiler)
    expect(await screen.findByText('Click to reveal')).toBeInTheDocument()

    fireEvent.click(spoiler)
    expect(screen.queryByText('Click to reveal')).toBeNull()
  })

  it("shows the site's tooltip on a mention of a user with no public profile", async () => {
    const { container } = render(
      <MarkdownContent html='<p>Thanks <strong class="mention">@bob</strong></p>' />
    )

    fireEvent.mouseOver(screen.getByText('@bob'))
    expect(
      await screen.findByText(
        "@bob doesn't have a public profile, but they've been notified of this mention."
      )
    ).toBeInTheDocument()

    fireEvent.mouseLeave(container.firstElementChild as Element)
    expect(
      screen.queryByText(/doesn't have a public profile/)
    ).not.toBeInTheDocument()
  })

  it('links each footnote to its note and back, and handles the click itself so the browser makes no jump', () => {
    render(<MarkdownContent html={FOOTNOTE_HTML} />)

    const reference = screen.getByRole('link', { name: '1' })
    const note = document.getElementById('user-content-ab12cd34-fn-1')
    expect(reference).toHaveAttribute('href', '#user-content-ab12cd34-fn-1')
    expect(note?.tagName).toBe('LI')
    expect(fireEvent.click(reference)).toBe(false)
    expect(note?.className).toMatch(/footnoteJumped/)

    const backLink = screen.getByRole('link', { name: '\u21a9\ufe0e' })
    expect(backLink).toHaveAttribute('href', `#${reference.id}`)
    expect(note).toContainElement(backLink)
    expect(fireEvent.click(backLink)).toBe(false)
  })
})
