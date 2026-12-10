// Puts the unread notification count at the start of the tab's title, as in
// "(3) Exercism", as the forum does. Full page loads, Turbo visits (and
// restores from Turbo's cache) and Inertia visits each set their own title,
// so a MutationObserver puts the count back whenever the title changes. The
// server renders the count into the title too (see document_title in
// MetaTagsHelper), so it shows from the first paint.
const COUNT_PREFIX = /^\(\d+\+?\) /

let unreadCount = 0
let observer: MutationObserver | null = null

export function titleWithCount(title: string, count: number): string {
  const titleWithoutCount = title.replace(COUNT_PREFIX, '')

  if (!(count > 0)) return titleWithoutCount

  return `(${count > 99 ? '99+' : count}) ${titleWithoutCount}`
}

// Setting the title changes the head again, so this only sets it when the
// count is missing or wrong. Otherwise the observer would run forever.
function applyCount(): void {
  const title = titleWithCount(document.title, unreadCount)
  if (document.title !== title) document.title = title
}

export function showNotificationsCountInTitle(count: number): void {
  unreadCount = count
  applyCount()

  if (observer) return

  observer = new MutationObserver(applyCount)
  observer.observe(document.head, {
    childList: true,
    subtree: true,
    characterData: true,
  })
}
