import React from 'react'
import {
  isChunkLoadError,
  safeReloadForChunkError,
} from './chunk-load-error-handler'

const MAX_RETRIES = 3
const RETRY_DELAY_MS = 1000

/**
 * Drop-in replacement for React.lazy that retries the dynamic import
 * on transient failures (network blips, CDN hiccups, etc.).
 */
export function lazy<T extends React.ComponentType<any>>(
  factory: () => Promise<{ default: T }>
): React.LazyExoticComponent<T> {
  return React.lazy(() =>
    importWithRetry(factory).catch((error) => {
      if (isChunkLoadError(error)) {
        safeReloadForChunkError()
        return new Promise<{ default: T }>(() => {})
      }
      throw error
    })
  )
}

/**
 * Retries a dynamic import on transient failures, then rejects with the
 * last error.
 */
export function importWithRetry<T>(
  factory: () => Promise<T>,
  retriesLeft = MAX_RETRIES
): Promise<T> {
  return factory().catch((error) => {
    if (retriesLeft <= 0) throw error

    return new Promise<T>((resolve) =>
      setTimeout(
        () => resolve(importWithRetry(factory, retriesLeft - 1)),
        RETRY_DELAY_MS
      )
    )
  })
}
