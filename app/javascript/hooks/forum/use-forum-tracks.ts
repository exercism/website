import { useEffect, useState } from 'react'
import type { ForumTrack } from '@/components/forum/types'
import { fetchTracks } from '@/utils/forum/api'
import { reportError } from '@/utils/forum/report-error'

// Every picker on the page shares one request, and the list stays for later
// visits within the forum, because tracks rarely change.
let tracks: ForumTrack[] | null = null
let request: Promise<ForumTrack[]> | null = null

function loadTracks(): Promise<ForumTrack[]> {
  request ??= fetchTracks().then(
    (fetched) => (tracks = fetched),
    (error: unknown) => {
      // The next picker to appear tries again.
      request = null
      throw error
    }
  )
  return request
}

/**
 * The tracks that the forum's track pickers offer. It is null while they load,
 * which includes the server's render, because the request starts in an
 * effect. If they can't be loaded, the list is empty.
 */
export function useForumTracks(): ForumTrack[] | null {
  const [list, setList] = useState<ForumTrack[] | null>(tracks)

  useEffect(() => {
    if (list) {
      return
    }
    let current = true
    loadTracks()
      .then((loaded) => current && setList(loaded))
      .catch((error: unknown) => {
        reportError(error)
        if (current) {
          setList([])
        }
      })
    return () => {
      current = false
    }
  }, [list])

  return list
}

// For tests, which need each case to start with nothing loaded.
export function forgetForumTracks(): void {
  tracks = null
  request = null
}
