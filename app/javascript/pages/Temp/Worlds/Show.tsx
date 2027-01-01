import React, { Suspense, lazy, useState } from 'react'
import { PageHead, type PageMeta } from '@/inertia/PageHead'
import { useHydrated } from '@/inertia/useHydrated'

type Props = { engineUrl: string; meta: PageMeta }

export default function Show({ engineUrl, meta }: Props): JSX.Element {
  // Jiki's editor and the worlds' animators only run in the browser, so the
  // SSR bundle leaves them out and the server renders a placeholder.
  const [Editor] = useState(() =>
    import.meta.env.SSR
      ? null
      : lazy(() => import('@/jiki/worlds/WorldsEditor'))
  )
  const hydrated = useHydrated()
  const placeholder = <p className="p-24">Loading…</p>

  return (
    <>
      <PageHead meta={meta} />
      {hydrated && Editor ? (
        <Suspense fallback={placeholder}>
          <Editor engineUrl={engineUrl} />
        </Suspense>
      ) : (
        placeholder
      )}
    </>
  )
}
