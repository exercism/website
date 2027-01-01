import React from 'react'
import * as Sentry from '@sentry/react'
import {
  isChunkLoadError,
  safeReloadForChunkError,
} from './chunk-load-error-handler'
import { isIgnoredEvent } from './sentry-ignored-events'
import { describeResponse } from './sentry-response'

// Both the esbuild packs and the Inertia (Vite) bundle call this. Copies of
// the same Sentry version share one global client, so when both bundles are on
// a page, the second call does nothing.
export function initSentry(): void {
  if (!process.env.SENTRY_DSN) return
  if (Sentry.getClient()) return

  Sentry.init({
    dsn: process.env.SENTRY_DSN,
    environment: process.env.NODE_ENV,
    enabled: process.env.NODE_ENV === 'production',
    sendDefaultPii: false,
    beforeSend: (original, hint) => {
      const event = describeResponse(original, hint)

      // Drop non-actionable dynamic import failures (network issues, stale chunks).
      // Error messages vary by browser:
      //   Chrome/Edge: "Failed to fetch dynamically imported module: <url>"
      //   Firefox:     "error loading dynamically imported module: <url>"
      //   Safari:      "Importing a module script failed."
      const isDynamicImportError = event.exception?.values?.some((ex) => {
        const msg = ex.value?.toLowerCase() || ''
        return (
          msg.includes('failed to fetch dynamically imported module') ||
          msg.includes('error loading dynamically imported module') ||
          msg.includes('importing a module script failed')
        )
      })
      if (isDynamicImportError) return null

      // Drop non-actionable Cloudflare Turnstile widget errors (browser extensions, privacy settings, etc.)
      const isTurnstileError = event.exception?.values?.some(
        (ex) =>
          ex.type?.includes('TurnstileError') ||
          ex.value?.includes('TurnstileError') ||
          ex.value?.includes('[Cloudflare Turnstile]')
      )
      if (isTurnstileError) return null

      // Drop AbortErrors — expected when fetch requests are cancelled
      // (e.g. user navigates away, component unmounts, React Query cancels stale requests)
      const isAbortError = event.exception?.values?.some(
        (ex) =>
          ex.type === 'AbortError' ||
          ex.value?.includes('AbortError') ||
          ex.value?.includes('Fetch is aborted') ||
          ex.value?.includes('The operation was aborted') ||
          ex.value?.includes('signal is aborted without reason')
      )
      if (isAbortError) return null

      // Drop non-actionable cross-origin postMessage errors (third-party iframes: Turnstile, YouTube, etc.)
      const isInvalidOriginError = event.exception?.values?.some((ex) =>
        ex.value?.includes('invalid origin')
      )
      if (isInvalidOriginError) return null

      // Drop non-actionable iframe readiness errors (third-party scripts or browser internals
      // accessing iframe.contentWindow before the frame is ready)
      const isFrameNotReadyError = event.exception?.values?.some((ex) =>
        ex.value?.includes('frame window is not ready')
      )
      if (isFrameNotReadyError) return null

      // Drop non-actionable network errors (connectivity loss, DNS failures, browser extensions blocking requests).
      // Messages vary by browser: Chrome="Failed to fetch", Firefox="NetworkError…", Safari="Load failed"
      const isNetworkError = event.exception?.values?.some(
        (ex) =>
          ex.value?.includes(
            'NetworkError when attempting to fetch resource'
          ) ||
          ex.value?.includes('Failed to fetch') ||
          ex.value?.includes('Load failed')
      )
      if (isNetworkError) return null

      // Drop non-actionable DOM removeChild errors (third-party scripts like reCAPTCHA
      // trying to clean up nodes that React has already unmounted)
      const isRemoveChildError = event.exception?.values?.some((ex) =>
        ex.value?.includes("Failed to execute 'removeChild' on 'Node'")
      )
      if (isRemoveChildError) return null

      // Drop errors from obfuscated browser extensions or injected scripts.
      // Obfuscated code uses hex variable names like _0x4761, _0x5e4966 etc.
      // Safari reports "Can't find variable: _0x...", Chrome reports "_0x... is not defined".
      // Also filter when stack frames reference webkit-masked-url (WebKit extension sandbox).
      const isObfuscatedExtensionError = event.exception?.values?.some((ex) => {
        const hasObfuscatedVar = /_0x[0-9a-f]+/.test(ex.value ?? '')
        const hasMaskedUrl = ex.stacktrace?.frames?.some((frame) =>
          frame.filename?.includes('webkit-masked-url')
        )
        return hasObfuscatedVar || hasMaskedUrl
      })
      if (isObfuscatedExtensionError) return null

      // Drop non-actionable promise rejections with non-Error values
      // (no stack trace, arbitrary strings from third-party code or browser extensions)
      const isNonErrorRejection = event.exception?.values?.some((ex) =>
        ex.value?.includes('Non-Error promise rejection captured with value:')
      )
      if (isNonErrorRejection) return null

      // Drop non-actionable localStorage/sessionStorage SecurityErrors (Safari private
      // browsing, restricted iframes, or strict cookie settings block storage access entirely)
      const isStorageAccessError = event.exception?.values?.some(
        (ex) =>
          ex.value?.includes(
            "read the 'localStorage' property from 'Window'"
          ) ||
          ex.value?.includes("read the 'sessionStorage' property from 'Window'")
      )
      if (isStorageAccessError) return null

      // Drop non-actionable "Maximum call stack size exceeded" errors.
      // These come from browser extensions, third-party scripts, or users
      // with cached bundles (the root cause in app code was fixed in #8408).
      // Stack traces for these are truncated by browsers and not useful in
      // minified production bundles.
      const isStackOverflowError = event.exception?.values?.some(
        (ex) =>
          ex.type === 'RangeError' &&
          ex.value?.includes('Maximum call stack size exceeded')
      )
      if (isStackOverflowError) return null

      // Drop non-actionable Stripe.js loading failures (ad blockers,
      // privacy extensions, or network issues preventing the script from loading).
      // Users already see a friendly fallback message in the UI.
      const isStripeLoadError = event.exception?.values?.some((ex) =>
        ex.value?.includes('Failed to load Stripe.js')
      )
      if (isStripeLoadError) return null

      // Drop non-actionable Turbo frame-missing errors (infrastructure 502s,
      // CDN errors, or other responses that don't include the expected
      // turbo-frame). The turbo:frame-missing handler provides a full page
      // visit fallback for the user experience.
      const isTurboFrameMissingError = event.exception?.values?.some((ex) =>
        ex.value?.includes('did not contain the expected <turbo-frame')
      )
      if (isTurboFrameMissingError) return null

      // Drop errors thrown by scripts that a network firewall or a translation
      // service injects into the page (Check Point ZeroPhishing, Google Translate).
      const INJECTED_SCRIPT_PATHS = [
        'zerophishing',
        '/zph/js/',
        'translate.googleapis.com',
      ]
      const isInjectedScriptError = event.exception?.values?.some((ex) =>
        ex.stacktrace?.frames?.some((frame) =>
          INJECTED_SCRIPT_PATHS.some((path) =>
            (frame.abs_path ?? frame.filename)?.includes(path)
          )
        )
      )
      if (isInjectedScriptError) return null

      // Drop errors from in-app browsers, webviews and browser extensions. Each
      // message names an object or script that our code never defines or calls:
      // Facebook/Instagram (IABInnerFrame), Android and iOS webviews (Java bridge,
      // WKWebView, nativeBridge, nativeIframe), crypto wallets (window.ethereum),
      // the Transover extension, extension messaging ("Receiving end does not
      // exist"), Safari autofill (_logicalFormForControl) and an extension that
      // calls apiget.ru.
      const FOREIGN_CODE_MESSAGES = [
        'IABInnerFrame',
        'Java bridge method invocation error',
        'WKWebView API client did not respond',
        'window.nativeBridge',
        "Identifier 'nativeIframe' has already been declared",
        'window.ethereum',
        'mainWorldSdk is not defined',
        "CustomElementRegistry.define: 'transover",
        'Receiving end does not exist',
        '_logicalFormForControl',
        'apiget.ru',
      ]
      const isForeignCodeError = event.exception?.values?.some((ex) =>
        FOREIGN_CODE_MESSAGES.some((message) => ex.value?.includes(message))
      )
      if (isForeignCodeError) return null

      // Drop Safari's form of the removeChild error filtered above.
      const isSafariRemoveChildError = event.exception?.values?.some(
        (ex) =>
          ex.type === 'NotFoundError' &&
          ex.value === 'The object can not be found here.'
      )
      if (isSafariRemoveChildError) return null

      // Drop reCAPTCHA's own timeouts, which happen inside Google's script.
      const isRecaptchaTimeout = event.exception?.values?.some((ex) =>
        ex.value?.startsWith('reCAPTCHA Timeout')
      )
      if (isRecaptchaTimeout) return null

      // Drop the browser's harmless "ResizeObserver loop limit exceeded" notice.
      const isResizeObserverNotice = event.exception?.values?.some((ex) =>
        ex.value?.includes('ResizeObserver loop limit exceeded')
      )
      if (isResizeObserverNotice) return null

      if (isIgnoredEvent(event)) return null

      const tag = document.querySelector<HTMLMetaElement>(
        'meta[name="user-id"]'
      )

      if (tag) {
        event.user = { id: tag.content }
        return event
      }

      // Sample 1% of errors from logged-out users
      return Math.random() < 0.01 ? event : null
    },
  })
}

type ErrorBoundaryType = React.ComponentType<any>

export const ErrorBoundary: ErrorBoundaryType = process.env.SENTRY_DSN
  ? Sentry.ErrorBoundary
  : ({ children }) => <>{children}</>

export const chunkErrorFallback: Sentry.FallbackRender = ({ error }) => {
  if (isChunkLoadError(error)) {
    safeReloadForChunkError()
  }
  return <></>
}
