import { decamelizeKeys } from 'humps'
import i18n from '@/i18n/i18n'
import { sendRequest } from '@/utils/send-request'
import { ForumRequestError, LoggedOutError } from './errors'
import type {
  DraftKey,
  ForumDraft,
  ForumExerciseOption,
  ForumPost,
  ForumThread,
  ForumTrack,
  ForumUser,
  MineFilter,
  PostRevision,
  QuickSearchResult,
  ThreadStatus,
  ThreadViewerState,
  WatchedList,
} from '@/components/forum/types'

export { ForumRequestError }

// The forum's JSON endpoints, for things that aren't a page visit.

const BASE = '/api/v2/forum'

// The API takes and returns snake_case keys, and the forum's types use
// camelCase, as the page props do. sendRequest camelizes the response with
// humps, which spells the keys as the page props do (contentHtml), so a post
// has the same keys whether it came from a page or from the API.
async function request<T>(
  method: string,
  path: string,
  body: unknown = null,
  base: string = BASE
): Promise<T> {
  const { fetch } = sendRequest({
    endpoint: `${base}${path}`,
    method,
    body:
      body === null
        ? null
        : JSON.stringify(decamelizeKeys(body as Record<string, unknown>)),
  })
  return (await fetch) as unknown as T
}

export async function fetchPostRevisions(
  postId: number
): Promise<PostRevision[]> {
  const { revisions } = await request<{ revisions: PostRevision[] }>(
    'GET',
    `/posts/${postId}/revisions`
  )
  return revisions
}

export interface FilterCounts {
  mine: Record<MineFilter, number>
  status: Record<ThreadStatus, number>
}

// The counts in the list's "Filter" dropdown. `list` is the list's URL, with its
// filters in the query string.
export async function fetchFilterCounts(list: string): Promise<FilterCounts> {
  return request(
    'GET',
    `/threads/filter_counts?list=${encodeURIComponent(list)}`
  )
}

// Both return the post's new number of likes.
export async function likePost(postId: number): Promise<number> {
  const { likesCount } = await write<{ likesCount: number }>(
    'POST',
    `/posts/${postId}/like`
  )
  return likesCount
}

export async function unlikePost(postId: number): Promise<number> {
  const { likesCount } = await write<{ likesCount: number }>(
    'DELETE',
    `/posts/${postId}/like`
  )
  return likesCount
}

// Reports a post to the moderators, with what the user said is wrong. The post
// comes back as the user now sees it, which depends on who wrote it.
export async function reportPost(
  postId: number,
  reason: string
): Promise<ForumPost> {
  const { post } = await write<{ post: ForumPost }>(
    'POST',
    `/posts/${postId}/report`,
    { reason }
  )
  return post
}

// A moderator approves or rejects a flagged or reported post from its thread,
// through its open review item. The moderation pages make the same call.
export async function decideOnReportedPost(
  reviewItemId: number,
  decision: 'approve' | 'reject'
): Promise<void> {
  await write(
    'POST',
    `/items/${reviewItemId}/${decision}`,
    {},
    '/api/v2/moderation'
  )
}

// A moderator approves a post that is waiting for Jev, so everyone sees it, as
// they would once Jev passed it.
export async function approvePost(postId: number): Promise<void> {
  await write('POST', `/posts/${postId}/approval`)
}

// Approves the user through the moderation pages' API, as Permanently Approve
// User does. That takes them out of purgatory, shows everything they wrote, and
// stops the checks on what they write.
export async function approveUser(handle: string): Promise<void> {
  await write(
    'POST',
    `/users/${encodeURIComponent(handle)}/approve`,
    {},
    '/api/v2/moderation'
  )
}

// Disables the user through the moderation pages' API. That hides everything
// they wrote, and they can't sign in.
// Disabling a user from one of their posts rejects that post too.
export async function disableUser(
  handle: string,
  postId?: number
): Promise<void> {
  await write(
    'POST',
    `/users/${encodeURIComponent(handle)}/disable`,
    postId === undefined
      ? {}
      : { contentType: 'Forum::Post', contentId: postId },
    '/api/v2/moderation'
  )
}

// The number of the last post the user has read, or 0.
export async function fetchReading(threadId: number): Promise<number> {
  const { lastReadPostNumber } = await request<{ lastReadPostNumber: number }>(
    'GET',
    `/threads/${threadId}/reading`
  )
  return lastReadPostNumber
}

export async function updateReading(
  threadId: number,
  lastReadPostNumber: number
): Promise<void> {
  await request('PATCH', `/threads/${threadId}/reading`, {
    postNumber: lastReadPostNumber,
  })
}

// For navigator.sendBeacon.
export function threadViewsUrl(threadId: number): string {
  return `${BASE}/threads/${threadId}/views`
}

// Saves a draft as the page closes. keepalive lets the request finish after the
// tab has closed.
export async function saveDraftOnLeave(
  key: DraftKey,
  draft: ForumDraft
): Promise<void> {
  await fetch(`${BASE}/drafts/${key}`, {
    method: 'PUT',
    keepalive: true,
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify(decamelizeKeys(draft)),
  })
}

export async function saveDraft(
  key: DraftKey,
  draft: ForumDraft
): Promise<void> {
  await request('PUT', `/drafts/${key}`, draft)
}

export async function deleteDraft(key: DraftKey): Promise<void> {
  await request('DELETE', `/drafts/${key}`)
}

export interface UploadedImage {
  url: string
  filename: string
  // The image as markdown, ready to insert.
  markdown: string
}

// Thrown when the server refuses a file, with the reason to show, such as
// "must be a valid SVG image".
export class UploadRejectedError extends Error {}

// The endpoint is shared with the rest of the site, so it isn't under BASE.
// sendRequest always sends JSON, so this doesn't use it.
export async function uploadImage(file: File): Promise<UploadedImage> {
  const body = new FormData()
  body.append('file', file)
  const response = await fetch('/api/v2/uploaded_images', {
    method: 'POST',
    body,
    headers: { accept: 'application/json' },
  })
  if (!response.ok) {
    if (response.status === 401 || response.status === 429) {
      throw (await refusalFrom(response)) ?? response
    }
    const reason = await uploadRejection(response)
    throw reason ? new UploadRejectedError(reason) : response
  }
  const { uploaded_image: image } = await response.json()
  return image
}

async function uploadRejection(response: Response): Promise<string | null> {
  if (response.status !== 400) {
    return null
  }
  try {
    const { error } = await response.json()
    return error?.errors?.file?.[0] ?? null
  } catch {
    return null
  }
}

export async function previewMarkdown(markdown: string): Promise<string> {
  const { html } = await request<{ html: string }>(
    'POST',
    '/markdown/preview',
    { contentMarkdown: markdown }
  )
  return html
}

export async function autocompleteUsers(query: string): Promise<ForumUser[]> {
  const { users } = await request<{ users: ForumUser[] }>(
    'GET',
    `/users/autocomplete?q=${encodeURIComponent(query)}`
  )
  return users
}

// Turns a refused write into a ForumRequestError. Failures with no reason to
// show, such as a network error or a 500, are thrown as they are.
async function write<T>(
  method: string,
  path: string,
  body: unknown = null,
  base: string = BASE
): Promise<T> {
  try {
    return await request<T>(method, path, body, base)
  } catch (error) {
    throw (await refusalFrom(error)) ?? error
  }
}

async function refusalFrom(error: unknown): Promise<ForumRequestError | null> {
  if (!(error instanceof Response)) {
    return null
  }
  if (error.status === 401) {
    return new LoggedOutError()
  }
  if (error.status === 429) {
    return new ForumRequestError(i18n.t('utils/forum/api.ts:tooFast'))
  }
  try {
    // The error body comes straight from the Response, so its keys are still
    // snake_case.
    const { error: reason } = await error.clone().json()
    const [fullMessage] = reason.full_messages ?? []
    if (fullMessage) {
      return new ForumRequestError(fullMessage)
    }
    return reason.message ? new ForumRequestError(reason.message) : null
  } catch {
    return null
  }
}

export interface NewThreadData {
  title: string
  categoryId: string | null
  trackSlug: string | null
  exerciseSlug: string | null
  locale: string | null
  contentMarkdown: string
}

export function createThread(data: NewThreadData): Promise<{
  thread: ForumThread
}> {
  return write('POST', '/threads', data)
}

// A moderator changes where a thread belongs. Only the keys given change, a
// null trackSlug clears the track (and so the exercise), and a null locale
// clears the language.
export interface ThreadKeysChange {
  categoryId?: string
  trackSlug?: string | null
  exerciseSlug?: string | null
  locale?: string | null
  locked?: boolean
  pinned?: boolean
}

// Moderators sort, lock and pin a thread with this.
export function updateThreadKeys(
  threadId: number,
  change: ThreadKeysChange
): Promise<{ thread: ForumThread }> {
  return write('PATCH', `/threads/${threadId}`, change)
}

// The thread's author and moderators rename a thread with this.
export function updateThreadTitle(
  threadId: number,
  title: string
): Promise<{ thread: ForumThread }> {
  return write('PATCH', `/threads/${threadId}/title`, { title })
}

// Both return whether the user is now watching the thread.
// Whether the user is now watching the thread, and how many people are.
export interface WatchResult {
  isWatching: boolean
  watchersCount: number
}

export async function watchThread(threadId: number): Promise<WatchResult> {
  return write<WatchResult>('POST', `/threads/${threadId}/watch`)
}

export async function unwatchThread(threadId: number): Promise<WatchResult> {
  return write<WatchResult>('DELETE', `/threads/${threadId}/watch`)
}

// Both return whether the user is now watching the list.
export async function watchCategory(list: WatchedList): Promise<boolean> {
  const { isWatching } = await write<{ isWatching: boolean }>(
    'POST',
    categoryWatchPath(list)
  )
  return isWatching
}

export async function unwatchCategory(list: WatchedList): Promise<boolean> {
  const { isWatching } = await write<{ isWatching: boolean }>(
    'DELETE',
    categoryWatchPath(list)
  )
  return isWatching
}

function categoryWatchPath(list: WatchedList): string {
  const query = new URLSearchParams()
  if (list.track) {
    query.set('track_slug', list.track)
  }
  if (list.exercise) {
    query.set('exercise_slug', list.exercise)
  }
  if (list.locale) {
    query.set('locale', list.locale)
  }
  const qs = query.toString()
  const path = `/categories/${list.categoryId}/watch`
  return qs ? `${path}?${qs}` : path
}

// The tracks that the track pickers offer. ForumTracks fetches them once for
// the page.
export async function fetchTracks(): Promise<ForumTrack[]> {
  const { tracks } = await request<{ tracks: ForumTrack[] }>('GET', '/tracks')
  return tracks
}

// The modal that a forum email's Unwatch link opens uses these. The person may
// not be signed in, so the token from the email says who they are.
export async function unwatchThreadWithToken(
  threadId: number,
  token: string
): Promise<WatchResult> {
  return write<WatchResult>('PATCH', `/threads/${threadId}/unwatch`, { token })
}

export async function unwatchCategoryWithToken(
  categoryId: string,
  token: string
): Promise<void> {
  await write('PATCH', `/categories/${categoryId}/unwatch`, { token })
}

// The exercises that the composer and the moderator's dropdown offer.
export async function fetchTrackExercises(
  trackSlug: string
): Promise<ForumExerciseOption[]> {
  const { exercises } = await request<{ exercises: ForumExerciseOption[] }>(
    'GET',
    `/tracks/${encodeURIComponent(trackSlug)}/exercises`
  )
  return exercises
}

// Moderators can delete any thread, and authors can delete theirs until it
// has a reply. The thread comes back as it was, to link to its category.
export function deleteThread(threadId: number): Promise<{
  thread: ForumThread
}> {
  return write('DELETE', `/threads/${threadId}`)
}

export interface ReplyResult {
  post: ForumPost
  thread: ForumThread
  // What the writer can do with the new post.
  viewerState: ThreadViewerState
}

export function createPost(
  threadId: number,
  contentMarkdown: string,
  replyToPostId: number | null
): Promise<ReplyResult> {
  return write('POST', `/threads/${threadId}/posts`, {
    contentMarkdown,
    replyToPostId,
  })
}

export function updatePost(
  postId: number,
  contentMarkdown: string
): Promise<{ post: ForumPost; thread: ForumThread }> {
  return write('PATCH', `/posts/${postId}`, { contentMarkdown })
}

// A deleted reply is removed, so post is null. If its author deletes the
// opening post after someone has replied, the post comes back as the
// placeholder that the thread page shows. Otherwise deleting the opening post
// deletes the thread, and thread is the thread as it was.
export interface DeletePostResult {
  post: ForumPost | null
  thread: ForumThread
  isThreadDeleted: boolean
}

export function deletePost(postId: number): Promise<DeletePostResult> {
  return write('DELETE', `/posts/${postId}`)
}

export interface ResolutionResult {
  thread: ForumThread
  // The posts whose isResolution changed.
  posts: ForumPost[]
}

export function markResolution(
  threadId: number,
  postId: number
): Promise<ResolutionResult> {
  return write('PATCH', `/threads/${threadId}/resolution`, { postId: postId })
}

export function unmarkResolution(threadId: number): Promise<ResolutionResult> {
  return write('DELETE', `/threads/${threadId}/resolution`)
}

// Where a moderator moves a thread's replies: the end of another thread, or a
// new thread that the first of them starts.
export interface PostsMove {
  postIds: number[]
  to: { threadId: number } | { title: string; categoryId: string }
}

// The post number is the first moved post's in its new thread, for the browser
// to visit.
export function movePosts(
  threadId: number,
  move: PostsMove
): Promise<{ thread: ForumThread; postNumber: number }> {
  return write('POST', `/threads/${threadId}/move`, move)
}

// The thread list's search dropdown. Signed-out visitors can use it.
export function fetchQuickSearch(q: string): Promise<QuickSearchResult> {
  return request('GET', `/search/quick?q=${encodeURIComponent(q)}`)
}
