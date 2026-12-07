import React, { Suspense, lazy, useState } from 'react'
import { EditorSkeleton } from '@/components/editor/EditorSkeleton'
import { loadEditor } from '@/components/editor/loadEditor'
import type { Props as EditorProps } from '@/components/editor/Props'
import { PageHead, type PageMeta } from '@/inertia/PageHead'
import { useHydrated } from '@/inertia/useHydrated'

type Props = EditorProps & { meta: PageMeta }

export default function Edit({ meta, ...editor }: Props): JSX.Element {
  // The editor (CodeMirror, the test runners) only runs in the browser. The
  // server renders a skeleton of it, and Vite leaves the editor out of the
  // SSR bundle altogether. In the browser, the editor starts loading in the
  // first render, while React hydrates the skeleton.
  const [Editor] = useState(() => {
    if (import.meta.env.SSR) return null

    const loading = loadEditor(editor.track.slug)
    // React subscribes when it first renders the editor, after hydration.
    // This stops a load that fails before then being reported as unhandled.
    // React still sees the failure and passes it to the page's error
    // boundary.
    loading.catch(() => {})

    return lazy(() => loading)
  })

  // The browser's first render hydrates the server's skeleton, so it renders
  // the skeleton too. The skeleton then stays until the editor, CodeMirror
  // and the track's language have all loaded.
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
