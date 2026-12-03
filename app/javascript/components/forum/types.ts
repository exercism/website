import type { Flair } from '@/components/common/HandleWithFlair'
import type { PageMeta } from '@/inertia/PageHead'

// These match the serializers in app/serializers/forum/ and the props that the
// controllers in app/controllers/forum/ pass to each page.

export interface ForumUser {
  handle: string
  avatar_url: string
  flair: Flair | null
  // Formatted for display, such as "1.2k".
  reputation: string
  // The user's public profile, or null if they haven't made one.
  profile_url: string | null
}

export interface ForumCategory {
  id: number
  slug: string
  // "general", or "programming/ruby" for a subcategory. Used in URLs, because
  // slugs are unique only within their parent.
  path: string
  name: string
  description: string | null
  parent_id: number | null
  threads_count: number
  is_staff_only: boolean
  // Present on top-level categories.
  subcategories?: ForumCategory[]
}

// The category as it appears on a thread: enough to link to it.
export type ForumCategoryRef = Pick<
  ForumCategory,
  'id' | 'slug' | 'path' | 'name'
>

export interface ForumThreadSummary {
  id: number
  slug: string
  title: string
  category: ForumCategoryRef
  tags: string[]
  author: ForumUser | null
  last_poster: ForumUser | null
  posts_count: number
  likes_count: number
  views_count: number
  is_resolved: boolean
  is_pinned: boolean
  is_closed: boolean
  created_at: string
  last_posted_at: string
  links: { self: string }
}

export interface ForumThread extends ForumThreadSummary {
  resolution_post: { id: number; number: number } | null
  // Only staff can see a deleted thread.
  is_deleted: boolean
}

// Enough of a thread to link to it and to name it.
export type ForumThreadRef = Pick<ForumThread, 'id' | 'slug' | 'title'>

export interface ForumPost {
  id: number
  thread_id: number
  number: number
  author: ForumUser | null
  reply_to_post_number: number | null
  content_markdown: string
  content_html: string
  likes_count: number
  revisions_count: number
  is_resolution: boolean
  created_at: string
  edited_at: string | null
  // Everyone but staff gets a deleted post as a placeholder, with no author
  // or content.
  is_deleted: boolean
}

export interface PaginationMeta {
  current_page: number
  total_count: number
  total_pages: number
  // Only on a thread's posts, which the thread page needs to know whether a
  // new reply fits on the page.
  per_page?: number
}

export interface Paginated<T> {
  results: T[]
  meta: PaginationMeta
}

export interface ForumTag {
  name: string
  threads_count: number
}

export interface ForumSearchResult {
  thread: ForumThreadSummary
  // The best-matching post, or null when only the title matched.
  post: { id: number; number: number; excerpt: string } | null
}

export interface SearchQuery {
  q: string
  category: string | null
  tag: string | null
  resolved: boolean
}

export type ThreadOrder = 'latest' | 'top'
export type PersonalThreadFilter = 'unread' | 'new'

export interface ThreadState {
  unread_count: number
  last_read_post_number: number | null
  is_new: boolean
}

// Keyed by thread id.
export type ThreadStates = Record<string, ThreadState>

export interface ThreadViewerState {
  liked_post_ids: number[]
  editable_post_ids: number[]
  deletable_post_ids: number[]
  can_mark_resolution: boolean
}

export interface PostRevision {
  number: number
  author: ForumUser | null
  content_markdown: string
  created_at: string
}

export interface ForumDraft {
  title?: string | null
  category_id?: number | null
  tag_names?: string[]
  content_markdown: string
}

// "new-thread", or "reply-<thread id>".
export type DraftKey = 'new-thread' | `reply-${number}`

// The post that a reply answers.
export interface ReplyTo {
  id: number
  number: number
  handle: string
}

// Props that every forum page has.
export interface ForumSharedProps {
  // Null for a signed-out visitor.
  viewer: ForumViewer | null
  errors: Record<string, string>
  // Only sent to a partial reload that asks for it.
  new_thread?: NewThread
}

export interface ForumViewer {
  handle: string
  is_onboarded: boolean
}

export interface NewThread {
  categories: ForumCategory[]
  tag_suggestions: string[]
  draft: ForumDraft | null
}

// The props that every forum page gets from its controller, apart from the
// shared props. The page's head tags are in meta.
export interface ForumPageProps {
  meta: PageMeta
}

export interface ThreadListProps extends ForumPageProps {
  threads: Paginated<ForumThreadSummary>
  // Empty for a signed-out visitor.
  thread_states: ThreadStates
  order: ThreadOrder
}

export interface HomeIndexProps extends ThreadListProps {
  categories: ForumCategory[]
  tags: ForumTag[]
  filter: PersonalThreadFilter | null
}

export interface CategoriesShowProps extends ThreadListProps {
  category: ForumCategory
  parent: ForumCategory | null
  categories: ForumCategory[]
}

export interface TagsShowProps extends ThreadListProps {
  tag: string
  categories: ForumCategory[]
  tags: ForumTag[]
}

export interface SearchIndexProps extends ForumPageProps {
  // Null when nothing has been searched for.
  results: Paginated<ForumSearchResult> | null
  categories: ForumCategory[]
  query: SearchQuery
}

export interface ThreadsShowProps extends ForumPageProps {
  thread: ForumThread
  posts: Paginated<ForumPost>
  // Null for a signed-out visitor.
  viewer_state: ThreadViewerState | null
  parent_category: ForumCategory | null
  // Set for /forum/t/<slug>/<id>/<post number>.
  post_number: number | null
  // Only sent to a partial reload that asks for it.
  reply_draft?: ForumDraft | null
}

export interface ThreadsNewProps extends NewThread, ForumPageProps {
  initial_category_id: number | null
}

export interface PostsNewProps extends ForumPageProps {
  thread: ForumThread
  reply_to: ReplyTo | null
  draft: ForumDraft | null
}
