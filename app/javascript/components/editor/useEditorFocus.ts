import { useEffect, useRef } from 'react'
import { FileEditorHandle } from './FileEditorCodeMirror'

export const useEditorFocus = ({
  editor,
  isProcessing,
  enabled = true,
}: {
  editor?: FileEditorHandle
  isProcessing: boolean
  // Off on phones, where focusing the code opens the on-screen keyboard over
  // the results the learner is about to read.
  enabled?: boolean
}): void => {
  const previouslyProcessedRef = useRef(false)

  useEffect(() => {
    if (!editor) {
      return
    }

    if (!previouslyProcessedRef.current) {
      previouslyProcessedRef.current = true

      return
    }

    if (isProcessing || !enabled) {
      return
    }

    editor.focus()
  }, [editor, isProcessing, enabled])
}
