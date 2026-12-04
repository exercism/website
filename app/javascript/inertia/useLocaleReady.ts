import { useEffect, useState } from 'react'
import { ensureLocale, localeIsReady } from '@/i18n/i18n'

// The Inertia bundle has its own copy of i18n. On a page in another language,
// it has to load that language's catalog before components that call
// useAppTranslation render, as initReact does for the esbuild islands.
// Until then, they would show the translation keys.
export function useLocaleReady(): boolean {
  const [ready, setReady] = useState(localeIsReady)

  useEffect(() => {
    if (ready) return

    ensureLocale().then(() => setReady(true))
  }, [ready])

  return ready
}
