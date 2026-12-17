// CodeMirror keeps its own cursor, so only the editor can take the focus
// without moving it. Each editor listens for this event on its own element.
const FOCUS_EDITOR_EVENT = 'forum:focus-editor'

export function requestEditorFocus(within: ParentNode | null): void {
  within
    ?.querySelector('[data-markdown-editor]')
    ?.dispatchEvent(new Event(FOCUS_EDITOR_EVENT))
}

export function onEditorFocusRequest(
  editor: HTMLElement,
  focus: () => void
): () => void {
  editor.addEventListener(FOCUS_EDITOR_EVENT, focus)
  return () => editor.removeEventListener(FOCUS_EDITOR_EVENT, focus)
}
