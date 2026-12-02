import { decamelizeKeys } from 'humps'
import { sendRequest } from '@/utils/send-request'
import type {
  DraftKey,
  ForumDraft,
  ForumPost,
  ForumThread,
  ForumUser,
  PostRevision,
  ThreadViewerState,
} from '@/components/forum/types'

// The forum's JSON endpoints, for things that aren't a page visit.

const BASE = '/api/v2/forum'

// sendRequest camelizes the response's keys, and the forum's types keep the
// serializers' snake case.
async function request<T>(
  method: string,
  path: string,
  body: unknown = null
): Promise<T> {
  const { fetch } = sendRequest({
    endpoint: `${BASE}${path}`,
    method,
    body: body === null ? null : JSON.stringify(body),
  })
  return decamelizeKeys(await fetch) as unknown as T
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

// Both return the post's new number of likes.
export async function likePost(postId: number): Promise<number> {
  const { likes_count } = await request<{ likes_count: number }>(
    'POST',
    `/posts/${postId}/like`
  )
  return likes_count
}

export async function unlikePost(postId: number): Promise<number> {
  const { likes_count } = await request<{ likes_count: number }>(
    'DELETE',
    `/posts/${postId}/like`
  )
  return likes_count
}

export async function updateReading(
  threadId: number,
  lastReadPostNumber: number
): Promise<void> {
  await request('PATCH', `/threads/${threadId}/reading`, {
    post_number: lastReadPostNumber,
  })
}

// For navigator.sendBeacon.
export function threadViewsUrl(threadId: number): string {
  return `${BASE}/threads/${threadId}/views`
}

export function draftUrl(key: DraftKey): string {
  return `${BASE}/drafts/${key}`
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

export interface Upload {
  url: string
  filename: string
  // The image as markdown, ready to insert.
  markdown: string
}

// Thrown when the server refuses a file, with the reason to show, such as
// "must be a valid SVG image".
export class UploadRejectedError extends Error {}

// sendRequest always sends JSON, so this doesn't use it.
export async function uploadImage(file: File): Promise<Upload> {
  const body = new FormData()
  body.append('file', file)
  const response = await fetch(`${BASE}/uploads`, {
    method: 'POST',
    body,
    headers: { accept: 'application/json' },
  })
  if (!response.ok) {
    const reason = await uploadRejection(response)
    throw reason ? new UploadRejectedError(reason) : response
  }
  const { upload } = await response.json()
  return upload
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
    { content_markdown: markdown }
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

// Thrown when a write is refused, with the reason to show the user, such as
// "Title is too short (minimum is 5 characters)".
export class ForumRequestError extends Error {}

const TOO_FAST = "You've gone too fast. Please wait a little and try again."

// Turns a refused write into a ForumRequestError. Failures with no reason to
// show, such as a network error or a 500, are thrown as they are.
async function write<T>(
  method: string,
  path: string,
  body: unknown = null
): Promise<T> {
  try {
    return await request<T>(method, path, body)
  } catch (error) {
    throw (await refusalFrom(error)) ?? error
  }
}

async function refusalFrom(error: unknown): Promise<ForumRequestError | null> {
  if (!(error instanceof Response)) {
    return null
  }
  if (error.status === 429) {
    return new ForumRequestError(TOO_FAST)
  }
  try {
    const { error: reason } = await error.clone().json()
    const [field, messages] =
      Object.entries<string[]>(reason.errors ?? {})[0] ?? []
    if (field) {
      return new ForumRequestError(`${humanize(field)} ${messages[0]}`)
    }
    return reason.message ? new ForumRequestError(reason.message) : null
  } catch {
    return null
  }
}

// "content_markdown" is shown as "Content markdown".
function humanize(field: string): string {
  const words = field.replace(/_/g, ' ')
  return words.charAt(0).toUpperCase() + words.slice(1)
}

export interface NewThreadData {
  title: string
  category_id: number | null
  tag_names: string[]
  content_markdown: string
}

export function createThread(data: NewThreadData): Promise<{
  thread: ForumThread
}> {
  return write('POST', '/threads', data)
}

// A thread can only be deleted by its author, until someone else replies.
// Deleting the opening post is the same thing.
export function deleteThread(threadId: number): Promise<{
  thread: ForumThread
}> {
  return write('DELETE', `/threads/${threadId}`)
}

export interface ReplyResult {
  post: ForumPost
  thread: ForumThread
  // What the writer can do with the new post.
  viewer_state: ThreadViewerState
}

export function createPost(
  threadId: number,
  content_markdown: string,
  replyToPostId: number | null
): Promise<ReplyResult> {
  return write('POST', `/threads/${threadId}/posts`, {
    content_markdown,
    reply_to_post_id: replyToPostId,
  })
}

export function updatePost(
  postId: number,
  content_markdown: string
): Promise<{ post: ForumPost }> {
  return write('PATCH', `/posts/${postId}`, { content_markdown })
}

// The post comes back as the placeholder that the thread page shows. This is
// for replies. The opening post is deleted with deleteThread.
export function deletePost(postId: number): Promise<{
  post: ForumPost
  thread: ForumThread
}> {
  return write('DELETE', `/posts/${postId}`)
}

export interface ResolutionResult {
  thread: ForumThread
  // The posts whose is_resolution changed.
  posts: ForumPost[]
}

export function markResolution(
  threadId: number,
  postId: number
): Promise<ResolutionResult> {
  return write('PATCH', `/threads/${threadId}/resolution`, { post_id: postId })
}

export function unmarkResolution(threadId: number): Promise<ResolutionResult> {
  return write('DELETE', `/threads/${threadId}/resolution`)
}
