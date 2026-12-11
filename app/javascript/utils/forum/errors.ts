import i18n from '@/i18n/i18n'

// Thrown when a write is refused, with the reason to show the user, such as
// "Title is too short (minimum is 5 characters)".
export class ForumRequestError extends Error {}

// Thrown when the user was logged out after the page loaded.
export class LoggedOutError extends ForumRequestError {
  constructor() {
    super(i18n.t('utils/forum/errors.ts:loggedOut'))
  }
}

// The reason the server gave, or the fallback if it gave none.
export function refusalMessage(error: unknown, fallback: string): string {
  return error instanceof ForumRequestError ? error.message : fallback
}
