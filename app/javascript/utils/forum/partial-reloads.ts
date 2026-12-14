import { router } from '@inertiajs/react'

// A partial reload's `only` names the props as the page object gives them, in
// snake_case. The server picks the props first and camelCases their keys after,
// so the page then reads them as threadStates, postNumber and so on. A live prop
// is in camelCase already (see live in app/inertia/page.rb).

// The props that differ between the pages of a list of threads. The meta prop
// holds the page's title, description and canonical URL, which name the
// category, track and exercise or locale. A test in
// test/controllers/forum/threads_controller_test.rb checks this list against
// the page object's props.
export const THREAD_LIST_PROPS = [
  'threads',
  'thread_states',
  'counts',
  'tab_counts',
  'category',
  'category_viewer_state',
  'track',
  'selected_track',
  'exercise',
  'locale',
  'mine',
  'status',
  'order',
  'filter',
  'meta',
]

// Goes to another list of threads, as a choice in a dropdown or a menu does.
// Only the props that differ between lists reload, and the page stays where it
// was scrolled to.
export function visitThreadList(href: string): void {
  router.get(
    href,
    {},
    { only: THREAD_LIST_PROPS, preserveState: true, preserveScroll: true }
  )
}

// The props that keep a thread's page up to date while it is open.
export const THREAD_LIVE_PROPS = [
  'thread',
  'posts',
  'viewerState',
  'moderation',
]

// The props that differ between the pages of a thread's posts.
export const THREAD_POSTS_PROPS = ['posts', 'viewerState', 'post_number']
