import { useState } from 'react'
import {
  loadComposerLayout,
  saveComposerLayout,
  type ComposerLayout,
} from '@/utils/forum/composer-layout'

/**
 * Where the editor's box shows the preview: the layout the user chose (kept in
 * localStorage), and which tab is open in the tabs layout and on a narrow
 * screen. No composer renders on the server, so the saved layout can be read
 * in the first render.
 */
export function useComposerLayout() {
  const [layout, setLayout] = useState<ComposerLayout>(loadComposerLayout)
  const [showPreview, setShowPreview] = useState(false)

  // A new layout starts on the text.
  const chooseLayout = (next: ComposerLayout) => {
    setLayout(next)
    saveComposerLayout(next)
    setShowPreview(false)
  }

  return { layout, chooseLayout, showPreview, setShowPreview }
}
