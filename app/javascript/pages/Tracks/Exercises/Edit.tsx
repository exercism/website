import React, { Suspense } from 'react'
import { lazy } from '@/utils/lazy-with-retry'
import { EditorSkeleton } from '@/components/editor/EditorSkeleton'
import type { Props as EditorProps } from '@/components/editor/Props'
import { PageHead, type PageMeta } from '@/inertia/PageHead'
import { useHydrated } from '@/inertia/useHydrated'

// The editor (CodeMirror, the test runners) only runs in the browser. The
// server renders a skeleton of it, and Vite leaves the editor out of the SSR
// bundle altogether.
const Editor = import.meta.env.SSR
  ? null
  : lazy(() => import('@/components/Editor'))

type Props = EditorProps & { meta: PageMeta }

export default function Edit({ meta, ...editor }: Props): JSX.Element {
  // The browser's first render hydrates the server's skeleton, so it renders
  // the skeleton too. The skeleton then stays while the editor's code loads.
  const hydrated = useHydrated()
  const skeleton = <EditorSkeleton {...editor} />

  return (
    <>
      <PageHead meta={meta} />
      {hydrated && Editor ? (
        <Suspense fallback={skeleton}>
          <Editor {...editor} />
        </Suspense>
      ) : (
        skeleton
      )}
    </>
  )
}
