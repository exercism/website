import { localePrefix } from '@/utils/forum/urls'

// The sign-in page sends the user back to `returnTo` afterwards.
export function signInPath(returnTo: string): string {
  return `${localePrefix()}/users/sign_in?auth_return_to=${encodeURIComponent(
    returnTo
  )}`
}

export function signUpPath(): string {
  return `${localePrefix()}/users/sign_up`
}

// Takes a signed-out visitor to sign in, and back to this page afterwards.
// Sign-in isn't an Inertia page, so the browser loads it in full.
export function goToSignIn(): void {
  const { pathname, search } = window.location
  window.location.assign(signInPath(`${pathname}${search}`))
}
