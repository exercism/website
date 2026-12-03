import type { Flair } from '@/components/common/HandleWithFlair'
import type { PageMeta } from '@/inertia/PageHead'

// These match the serializers in app/serializers/forum/ and the props that the
// controllers in app/controllers/forum/ pass to each page.

export interface ForumUser {
  handle: string
  avatarUrl: string
  flair: Flair | null
  // Formatted for display, such as "1.2k".
  reputation: string
  // The user's public profile, or null if they haven't made one.
  profileUrl: string | null
}

export interface ForumCategory {
  id: number
  slug: string
  // "general", or "programming/ruby" for a subcategory. Used in URLs, because
  // slugs are unique only within their parent.
  path: string
  name: string
  description: string | null
  parentId: number | null
  threadsCount: number
  isStaffOnly: boolean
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
  lastPoster: ForumUser | null
  postsCount: number
  likesCount: number
  viewsCount: number
  isResolved: boolean
  isPinned: boolean
  isClosed: boolean
  createdAt: string
  lastPostedAt: string
  links: { self: string }
}

export interface ForumThread extends ForumThreadSummary {
  resolutionPost: { id: number; number: number } | null
  // Only moderators can see a deleted thread.
  isDeleted: boolean
}

// Enough of a thread to link to it and to name it.
export type ForumThreadRef = Pick<ForumThread, 'id' | 'slug' | 'title'>

export interface ForumPost {
  id: number
  threadId: number
  number: number
  author: ForumUser | null
  replyToPostNumber: number | null
  contentMarkdown: string
  contentHTML: string
  likesCount: number
  revisionsCount: number
  isResolution: boolean
  createdAt: string
  editedAt: string | null
  // Everyone but moderators gets a deleted post as a placeholder, with no author
  // or content.
  isDeleted: boolean
}

export interface PaginationMeta {
  currentPage: number
  totalCount: number
  totalPages: number
  // Only on a thread's posts, which the thread page needs to know whether a
  // new reply fits on the page.
  perPage?: number
}

export interface Paginated<T> {
  results: T[]
  meta: PaginationMeta
}

export interface ForumTag {
  name: string
  threadsCount: number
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
  unreadCount: number
  lastReadPostNumber: number | null
  isNew: boolean
}

// Keyed by thread id.
export type ThreadStates = Record<string, ThreadState>

export interface ThreadViewerState {
  likedPostIds: number[]
  editablePostIds: number[]
  deletablePostIds: number[]
  canMarkResolution: boolean
  // False in a closed or deleted thread, except for a moderator in a closed one.
  canReply: boolean
}

export interface PostRevision {
  number: number
  author: ForumUser | null
  contentMarkdown: string
  createdAt: string
}

export interface ForumDraft {
  title?: string | null
  categoryId?: number | null
  tagNames?: string[]
  contentMarkdown: string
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
  newThread?: NewThread
}

export interface ForumViewer {
  handle: string
  isOnboarded: boolean
}

export interface NewThread {
  categories: ForumCategory[]
  tagSuggestions: string[]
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
  threadStates: ThreadStates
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
  viewerState: ThreadViewerState | null
  parentCategory: ForumCategory | null
  // Set for /forum/t/<slug>/<id>/<post number>.
  postNumber: number | null
  // Only sent to a partial reload that asks for it.
  replyDraft?: ForumDraft | null
}

export interface ThreadsNewProps extends NewThread, ForumPageProps {
  initialCategoryId: number | null
}

export interface PostsNewProps extends ForumPageProps {
  thread: ForumThread
  replyTo: ReplyTo | null
  draft: ForumDraft | null
}
