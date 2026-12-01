import type { HttpRequestConfig, Page } from '@inertiajs/core'
import { csrfHeaders } from '@/utils/csrf-token'

// Inertia's HTTP client would send the token from an XSRF-TOKEN cookie, but
// a cookie stops Cloudflare caching a page, so the site never sets one. This
// adds the token from the csrf-token meta tag to each request that changes
// something, as the rest of the site's JavaScript does.
export function withCsrfToken(config: HttpRequestConfig): HttpRequestConfig {
  if (config.method.toLowerCase() === 'get') return config

  const url = new URL(config.url, window.location.href)
  if (url.origin !== window.location.origin) return config

  return { ...config, headers: { ...csrfHeaders(), ...config.headers } }
}

// Signing in or out gives the session a new token. Every Inertia response
// carries the current one (see InertiaConcern), so after each visit the meta
// tag is brought up to date, for this bundle and for the esbuild packs.
export function updateCsrfMetaTag(page: Page): void {
  const token = page.props.csrfToken
  if (typeof token !== 'string') return

  document
    .querySelector<HTMLMetaElement>('meta[name="csrf-token"]')
    ?.setAttribute('content', token)
}
