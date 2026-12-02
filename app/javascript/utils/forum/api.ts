import { decamelizeKeys } from 'humps'
import { sendRequest } from '@/utils/send-request'
import type {
  DraftKey,
  ForumDraft,
  ForumUser,
  PostRevision,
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
