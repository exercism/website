// The sign-in page sends the user back to `returnTo` afterwards.
export function signInPath(returnTo: string): string {
  return `/users/sign_in?auth_return_to=${encodeURIComponent(returnTo)}`
}

// Takes a signed-out visitor to sign in, and back to this page afterwards.
// Sign-in isn't an Inertia page, so the browser loads it in full.
export function goToSignIn(): void {
  const { pathname, search } = window.location
  window.location.assign(signInPath(`${pathname}${search}`))
}
