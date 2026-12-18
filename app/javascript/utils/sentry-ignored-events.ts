import type { ErrorEvent, Exception, StackFrame } from '@sentry/react'

// Each check below matches errors that come from browser extensions, automation
// scripts, old browsers, a library's own code or a student's solution. None of
// them has a cause we can fix in our code, and the user can carry on in each
// case.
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

  // The in-browser JavaScript test runner loads a student's code from blob URLs.
  // Nothing else on the site runs code from one, so these are errors in the
  // student's own solution.
  (_, frames) =>
    frames.some((frame) =>
      frame.filename?.startsWith('blob:https://exercism.org/')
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
]

export function isIgnoredEvent(event: ErrorEvent): boolean {
  return (
    event.exception?.values?.some((ex) => {
      const frames = ex.stacktrace?.frames ?? []
      return CHECKS.some((check) => check(ex, frames))
    }) ?? false
  )
}
