const SELECTOR = 'details.language-switcher[open]'
const CLOSE = '.dropdown-close'

/**
 * The user menu's language list is a <details>, which only closes when its
 * summary is tapped again. On a phone the open list covers most of the menu,
 * so a tap outside it or Escape closes it too.
 *
 * Both listeners run in the capture phase so they act before the user menu's
 * own handlers, which would close the whole menu on the same mousedown or
 * Escape. A tap outside only closes the list: the click it produces is
 * swallowed, so it can't follow a menu link that was hidden underneath.
 */
export function initUserMenuLanguageSwitcher(): void {
  if (typeof document === 'undefined') return

  let swallowNextClick = false

  document.addEventListener(
    'mousedown',
    (event) => {
      // A mousedown that produced no click (a drag, say) must not leave the
      // flag set for some later, unrelated click.
      swallowNextClick = false

      const open = openSwitcher()
      if (!open || isInside(open, event.target)) return

      open.open = false

      // The phone menu's close button closes everything in one tap.
      if (event.target instanceof Element && event.target.closest(CLOSE)) {
        return
      }

      swallowNextClick = true
      event.stopPropagation()
    },
    true
  )

  document.addEventListener(
    'click',
    (event) => {
      if (!swallowNextClick) return

      swallowNextClick = false
      event.preventDefault()
      event.stopPropagation()
    },
    true
  )

  document.addEventListener(
    'keydown',
    (event) => {
      if (event.key !== 'Escape') return

      const open = openSwitcher()
      if (!open) return

      open.open = false
      open.querySelector('summary')?.focus()
      event.preventDefault()
      event.stopPropagation()
    },
    true
  )
}

function openSwitcher(): HTMLDetailsElement | null {
  return document.querySelector<HTMLDetailsElement>(SELECTOR)
}

function isInside(element: Element, target: EventTarget | null): boolean {
  return target instanceof Node && element.contains(target)
}
