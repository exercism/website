/**
 * Forum::Post::RenderMentions renders an @mention of a user with no public
 * profile as <strong class="mention">, with no link. MarkdownContent shows the
 * site's tooltip on it, to say that the user was still notified.
 */

const UNLINKED_MENTION = 'strong.mention'

// Return the unlinked mention that an element is in, and the handle it names.
export function unlinkedMentionAt(
  target: EventTarget | null
): { element: HTMLElement; handle: string } | null {
  const element =
    target instanceof Element
      ? target.closest<HTMLElement>(UNLINKED_MENTION)
      : null
  if (!element) {
    return null
  }
  return { element, handle: (element.textContent ?? '').replace(/^@/, '') }
}
