import type { ErrorEvent, Exception, StackFrame } from '@sentry/react'

// Each check below matches one error that comes from browser extensions,
// automation scripts, old browsers or a library's own code. None of them has
// a cause we can fix in our code, and the user can carry on in each case.
//
// The bundles are minified, so in the browser the stack frames of our code and
// of our libraries have minified names. The checks match on the message, or on
// frames from code that isn't ours.
const CHECKS: ((ex: Exception, frames: StackFrame[]) => boolean)[] = [
  // Crypto wallet extensions, in-browser ad SDKs and Google API clients in
  // extensions reject promises with plain objects such as `{ code: 4001,
  // message: "User rejected the request." }` or `{ code: 400, message:
  // "TOKEN_EXPIRED", status: "INVALID_ARGUMENT" }`. Our code always rejects
  // with an Error or a fetch Response.
  (ex, frames) =>
    ex.type === 'UnhandledRejection' &&
    /^Object captured as promise rejection with keys: code, message(, status)?$/.test(
      ex.value ?? ''
    ) &&
    frames.length === 0,

  // Automation scripts replace `addEventListener` with a wrapper that calls
  // each listener straight away with a fake event that has no target. A real
  // browser never does this, so the focus-visible polyfill's mousemove
  // listener reads `target.nodeName` of undefined.
  (ex, frames) =>
    ex.type === 'TypeError' &&
    (ex.value ?? '').includes('nodeName') &&
    frames.some(
      (frame) =>
        frame.filename === '<anonymous>' &&
        frame.function === 'EventTarget.addEventListener'
    ),

  // Firefox's form of "Maximum call stack size exceeded", which sentry.tsx
  // already drops for the other browsers.
  (ex) => ex.type === 'InternalError' && ex.value === 'too much recursion',

  // CodeMirror reads `pendingKey.force` in its own promise after an input
  // method changes the DOM, when there is no pending key. The edit has already
  // been applied by then. Safari, Chrome and Firefox word it differently.
  (ex) =>
    ex.type === 'TypeError' &&
    /^(null is not an object \(evaluating '[\w$]+\.force'\)|Cannot read properties of null \(reading 'force'\)|can't access property "force", [\w$]+ is null)$/.test(
      ex.value ?? ''
    ),

  // media-chrome (inside the Mux video player) updates its template after
  // Firefox has removed the player's nodes from the page.
  (ex) =>
    ex.type === 'TypeError' &&
    /^can't access property "insertBefore", [\w$]+ is null$/.test(
      ex.value ?? ''
    ),

  // Browsers older than Chrome 88 don't support the `:is()` selector that
  // media-chrome uses to find chapter tracks.
  (ex) =>
    ex.type === 'SyntaxError' &&
    (ex.value ?? '').includes(':is(video,audio) > track') &&
    (ex.value ?? '').includes('is not a valid selector'),
  // Stripe's iframe reports a late load error after the donation modal has
  // closed and destroyed the Element, and Stripe's own code then destroys it a
  // second time. The user sees nothing. The same error from our code is kept.
  (ex, frames) =>
    (ex.value ?? '').includes('This Element has already been destroyed') &&
    frames.some((frame) =>
      frame.abs_path?.startsWith('https://js.stripe.com/')
    ),

  // Browsers refuse to start a video if the user's settings block autoplay.
  // The video stays on its first frame. These arrive with no stack.
  (ex) => ex.type === 'NotAllowedError' && (ex.value ?? '').includes('play'),
]

export function isIgnoredEvent(event: ErrorEvent): boolean {
  return (
    event.exception?.values?.some((ex) => {
      const frames = ex.stacktrace?.frames ?? []
      return CHECKS.some((check) => check(ex, frames))
    }) ?? false
  )
}
