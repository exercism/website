import React, { Suspense } from 'react'
import Editor from '@/components/Editor'
import type { Props as EditorProps } from '@/components/editor/Props'
import { RenderLoader } from '@/components/common'
import { PageHead, type PageMeta } from '@/inertia/PageHead'
import { useLocaleReady } from '@/inertia/useLocaleReady'

type Props = EditorProps & { meta: PageMeta }

// The wrapper has the classes of the React island in the old HAML view. The
// editor stylesheet uses c-react-wrapper-editor to make the editor fill the
// window.
export default function Edit({ meta, ...editor }: Props): JSX.Element {
  const localeReady = useLocaleReady()

  return (
    <>
      <PageHead meta={meta} />
      <div className="c-react-component c-react-wrapper-editor">
        {localeReady ? (
          <Suspense fallback={RenderLoader()}>
            <Editor {...editor} />
          </Suspense>
        ) : (
          RenderLoader()
        )}
      </div>
    </>
  )
}
