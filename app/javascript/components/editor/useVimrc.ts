import { useEffect } from 'react'
import { applyVimrc } from '../misc/CodeMirror/vimrc'

export function useVimrc(vimrc: string, enabled: boolean): void {
  useEffect(() => {
    if (!enabled) return

    let cancelled = false
    import('@replit/codemirror-vim').then(({ Vim }) => {
      if (!cancelled) applyVimrc(Vim, vimrc)
    })

    return () => {
      cancelled = true
    }
  }, [vimrc, enabled])
}
