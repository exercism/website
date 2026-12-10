// Lets a page change the count beside an item in a menu rendered by
// LazyDropdown, such as the unread conversations beside Messages in the
// profile menu, without a reload. The menu and the page can be in different
// bundles, so they talk through a window event.

const EVENT = 'exercism:menu-item-count'

type Detail = { item: string; count: number }

export function setMenuItemCount(item: string, count: number): void {
  window.dispatchEvent(
    new CustomEvent<Detail>(EVENT, { detail: { item, count } })
  )
}

// Calls back with each change. `item` is one of the item's classes, such as
// "messages" for the item with the classes "opt messages".
export function onMenuItemCount(
  callback: (item: string, count: number) => void
): () => void {
  const listener = (event: Event) => {
    const { item, count } = (event as CustomEvent<Detail>).detail
    callback(item, count)
  }
  window.addEventListener(EVENT, listener)
  return () => window.removeEventListener(EVENT, listener)
}

// The item's HTML with its .unread-count badge showing the count, or with no
// badge for 0.
export function withCount(html: string, count: number): string {
  const template = document.createElement('template')
  template.innerHTML = html
  const link = template.content.querySelector('a')
  if (!link) return html

  let badge = link.querySelector('.unread-count')
  if (count === 0) {
    badge?.remove()
  } else {
    if (!badge) {
      badge = document.createElement('span')
      badge.className = 'unread-count'
      link.append(badge)
    }
    badge.textContent = String(count)
  }
  return template.innerHTML
}
