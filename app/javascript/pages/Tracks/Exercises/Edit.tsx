import React from 'react'
import Editor from '@/components/Editor'
import type { Props as EditorProps } from '@/components/editor/Props'
import { PageHead, type PageMeta } from '@/inertia/PageHead'

type Props = EditorProps & { meta: PageMeta }

export default function Edit({ meta, ...editor }: Props): JSX.Element {
  return (
    <>
      <PageHead meta={meta} />
      <Editor {...editor} />
    </>
  )
}
