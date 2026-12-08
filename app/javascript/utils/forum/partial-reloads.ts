// A partial reload's `only` names the props as the page object gives them, in
// snake_case. The server picks the props first and camelCases their keys after,
// so the page then reads them as threadStates, viewerState and so on.

// The props that differ between the pages of a list of threads.
export const THREAD_LIST_PROPS = [
  'threads',
  'thread_states',
  'counts',
  'tab_counts',
  'category',
  'category_viewer_state',
  'track',
  'mine',
  'status',
  'order',
  'filter',
]

// The props that differ between the pages of a thread's posts.
export const THREAD_POSTS_PROPS = ['posts', 'viewer_state', 'post_number']
