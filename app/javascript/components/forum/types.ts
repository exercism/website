import type { Flair } from '@/components/types'
import type { PageMeta } from '@/inertia/PageHead'

// These match the serializers in app/serializers/forum/ and the props given to
// each page by the page objects in app/inertia/forum/.

export interface ForumUser {
  handle: string
  avatarUrl: string
  // Every flair the user has, in the order to show them.
  flairs: Flair[]
  // null for exercism-agent and the ghost user.
  reputation: number | null
  // The user's public profile, or null if they haven't made one.
  profileUrl: string | null
}

export interface ForumCategory {
  // The category's key, such as "programming" or "support_translation". It
  // never changes.
  id: string
  slug: string
  // "programming", or "support/translation" for a subcategory. The
  // list's URL is /forum/<path>, because slugs are unique only within their
  // parent.
  path: string
  name: string
  description: string | null
  parentId: string | null
  threadsCount: number
  // Who can see the category. A subcategory can be for fewer people than
  // its parent.
  audience: 'everyone' | 'bootcamp' | 'moderators' | 'maintainer_admins'
  // Only moderators can start threads here, such as in Announcements.
  isModeratorsOnlyThreads: boolean
  // Threads here can be about a track, so the list has a track filter.
  isTrackSpecific: boolean
  // Threads here can be about a language, so the list has a language filter.
  isLocaleSpecific: boolean
  // The languages threads here can be about. Present when isLocaleSpecific.
  locales?: ForumLocale[]
  // Present on top-level categories.
  subcategories?: ForumCategory[]
}

// A language a Translation thread can be about, such as
// { code: 'pt-BR', name: 'português do Brasil (Brazilian Portuguese)' }.
export interface ForumLocale {
  code: string
  name: string
}

// The category as it appears on a thread: enough to link to it. A
// subcategory comes with its parent.
export interface ForumCategoryRef {
  id: string
  slug: string
  path: string
  name: string
  // Threads here can be about a track, so its list can be filtered by track.
  isTrackSpecific?: boolean
  // Threads here can be about a language, so its list can be filtered by
  // language.
  isLocaleSpecific?: boolean
  parent?: Omit<
    ForumCategoryRef,
    'parent' | 'isTrackSpecific' | 'isLocaleSpecific'
  > | null
}

export interface ForumTrack {
  slug: string
  title: string
  iconUrl: string
}

export interface ForumExercise {
  slug: string
  title: string
}

// An exercise in the exercise pickers, which the API sends with its icon.
export interface ForumExerciseOption extends ForumExercise {
  iconUrl: string
}

// The exercise a thread is about, with its icon and the URL of its page.
export interface ForumThreadExercise extends ForumExercise {
  iconUrl: string
  url: string
}

export interface ForumThreadSummary {
  id: number
  slug: string
  // As written, with any shortcodes. titleHtml shows them as emoji and icons.
  title: string
  titleHtml: string
  category: ForumCategoryRef
  track: ForumTrack | null
  exercise: ForumThreadExercise | null
  // The language a Translation thread is about, such as "pt-BR", and its name.
  locale: string | null
  localeName: string | null
  author: ForumUser | null
  lastPoster: ForumUser | null
  // Whether the last post (lastPoster, lastPostedAt) is a reply. If it isn't,
  // the last post is the opening post.
  isLastPostReply: boolean
  // The people in the list's People column: the starter first, then the people
  // who posted most, with the last poster last. Up to five.
  participants: ForumUser[]
  postsCount: number
  likesCount: number
  viewsCount: number
  isResolved: boolean
  isPinned: boolean
  isLocked: boolean
  createdAt: string
  lastPostedAt: string
  links: { self: string }
}

// Enough of a thread's answer for the box under its opening post, wherever the
// answer is in the thread. While a moderator checks the answer, it has no author
// and an empty excerpt.
export interface ResolutionPostSummary {
  id: number
  number: number
  author: ForumUser | null
  // Plain text, with spoilers and code left out.
  excerpt: string
  // The thread's author or a moderator. Null if their account was deleted.
  markedBy: ForumUser | null
}

export interface ForumThread extends ForumThreadSummary {
  resolutionPost: ResolutionPostSummary | null
  // How many people are watching the thread.
  watchersCount: number
}

// Enough of a thread to link to it and to name it. A reply to the thread itself
// also names its author.
export type ForumThreadRef = Pick<ForumThread, 'id' | 'slug' | 'title'> &
  Partial<Pick<ForumThread, 'author'>>

export interface ForumPost {
  id: number
  threadId: number
  number: number
  author: ForumUser | null
  replyToPostNumber: number | null
  contentMarkdown: string
  contentHtml: string
  likesCount: number
  revisionsCount: number
  isResolution: boolean
  createdAt: string
  editedAt: string | null
  // A placeholder with no author or content, for an opening post its author
  // deleted, or for others, a post by a disabled author.
  isDeleted: boolean
  // Others see the post as being checked: it is flagged, or its author is in
  // purgatory. They get no author or content.
  isBeingChecked: boolean
  // Why others don't see the post as normal, or, for moderators, that someone
  // reported it. Only its author and moderators get it.
  moderation: PostModeration | null
}

export interface PostModeration {
  // awaiting_check: only the author and moderators see it until Jev has checked it.
  // flagged: others see it as being checked.
  // author_in_purgatory: others see it as being checked.
  // author_disabled: others see it as deleted.
  // reported: someone reported a trusted author's post. Others see it as
  // normal, and only moderators get this state.
  state:
    | 'awaiting_check'
    | 'flagged'
    | 'author_in_purgatory'
    | 'author_disabled'
    | 'reported'
  // The post's open review item, for moderators to approve or delete it. A post
  // by an author in purgatory usually has none, because the report is about the
  // author.
  reviewItemId: number | null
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

export interface ForumSearchResult {
  thread: ForumThreadSummary
  // The best-matching post, or null when only the title matched.
  post: { id: number; number: number; excerpt: string } | null
}

export interface SearchQuery {
  // The words and filters as typed, such as "mutex track:go status:open".
  q: string
}

// What the thread list's quick search offers: threads, or the values that fit the
// filter being typed.
export interface QuickSearchThread {
  id: number
  title: string
  titleHtml: string
  path: string
  category: string
  isResolved: boolean
}

export interface QuickSearchSuggestion {
  kind: 'category' | 'track' | 'user'
  label: string
  // The text that replaces the word being typed.
  insert: string
}

export interface QuickSearchResult {
  threads: QuickSearchThread[]
  suggestions: QuickSearchSuggestion[]
}

export type ThreadOrder = 'latest' | 'top'
export type PersonalThreadFilter = 'unread' | 'new'

export interface ThreadState {
  unreadCount: number
  lastReadPostNumber: number | null
  hasNewerPosts: boolean
  isNew: boolean
}

// Keyed by thread id.
export type ThreadStates = Record<string, ThreadState>

export interface ThreadViewerState {
  likedPostIds: number[]
  editablePostIds: number[]
  deletablePostIds: number[]
  // False when the viewer is the thread's author and someone else has replied:
  // then deleting the opening post keeps the thread and its replies.
  deletingOpeningPostDeletesThread: boolean
  // Moderators can delete any thread, and authors can while every reply is
  // their own. The page offers it on a deleted opening post.
  canDeleteThread: boolean
  // Whoever can edit the opening post: its author and moderators.
  canEditTitle: boolean
  canMarkResolution: boolean
  // False in a locked thread, except for a moderator.
  canReply: boolean
  isWatching: boolean
  // Maturing and trusted users can report other people's posts.
  canReport: boolean
  reportedPostIds: number[]
}

export interface PostRevision {
  number: number
  author: ForumUser | null
  contentMarkdown: string
  createdAt: string
}

export interface ForumDraft {
  title?: string | null
  categoryId?: string | null
  trackSlug?: string | null
  exerciseSlug?: string | null
  locale?: string | null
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
  isModerator: boolean
}

// The track picker fetches the tracks itself (ForumTracks).
export interface NewThread {
  categories: ForumCategory[]
  draft: ForumDraft | null
}

// The props that every forum page gets from its page object, apart from the
// ones every forum page shares (viewer and new_thread). The page's head tags
// are in meta.
export interface ForumPageProps {
  meta: PageMeta
}

export type MineFilter = 'started' | 'involved' | 'watching'
export type ThreadStatus = 'resolved' | 'unresolved'

// The threads that wait for the user (unread and new together), as shown on the
// category cards, with one for each top-level category.
export interface ThreadCounts {
  all: number
  categories: { id: string; count: number }[]
}

// Whether the signed-in user watches the list being shown, which is a category
// or the part of it about a track, an exercise or a language. watchingWithin
// names a wider list they watch, which includes this one.
export interface CategoryViewerState {
  isWatching: boolean
  watchingWithin: string | null
}

// What a category watch covers. With no track or locale, it is the whole
// category.
export interface WatchedList {
  categoryId: string
  // A track's slug, or "general" for threads about no track.
  track: string | null
  exercise: string | null
  locale: string | null
}

export interface ThreadsIndexProps extends ForumPageProps {
  threads: Paginated<ForumThreadSummary>
  // Empty for a signed-out visitor.
  threadStates: ThreadStates
  // Null for a signed-out visitor, as are the tabs' counts.
  counts: ThreadCounts | null
  tabCounts: Record<PersonalThreadFilter, number> | null
  // The category being listed, or null for all threads.
  category: ForumCategory | null
  // Null for a signed-out visitor, and for the list of all threads.
  categoryViewerState: CategoryViewerState | null
  categories: ForumCategory[]
  // A track's slug, "general" for threads about no track, or null.
  track: string | null
  // The track, when the list is of one track's threads. The track picker
  // fetches the other tracks itself.
  selectedTrack: ForumTrack | null
  // One of the track's exercises, or null.
  exercise: ForumExercise | null
  // The language a Translation list is filtered by, such as "pt-BR", or null.
  locale: string | null
  mine: MineFilter[]
  status: ThreadStatus | null
  order: ThreadOrder
  filter: PersonalThreadFilter | null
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
  // For moderators: what the category dropdown offers (the track and exercise
  // dropdowns fetch theirs), and the numbers of the posts they have to decide
  // on, on every page of the thread.
  moderation: { categories: ForumCategory[]; postsToCheck: number[] } | null
  // Set for /forum/t/<slug>/<id>/<post number>.
  postNumber: number | null
  // Set when the URL has a forum email's ?unwatch= token.
  unwatch: ThreadUnwatch | null
  // Only sent to a partial reload that asks for it.
  replyDraft?: ForumDraft | null
}

export interface ThreadsNewProps extends NewThread, ForumPageProps {
  initialCategoryId: string | null
  initialTrackSlug: string | null
  initialExerciseSlug: string | null
  initialLocale: string | null
}

export interface PostsNewProps extends ForumPageProps {
  thread: ForumThread
  replyTo: ReplyTo | null
  draft: ForumDraft | null
}

// The category is set if the email was about a new thread in a category the
// person watches. If they watch only part of it, the name says which part, such
// as "Programming › Ruby". isViewer says whether the signed-in user is the person the email
// went to.
export type ThreadUnwatch =
  | { isValid: false }
  | {
      isValid: true
      token: string
      category: { id: string; name: string } | null
      isViewer: boolean
    }
