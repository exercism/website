import { usePage } from '@inertiajs/react'
import type { ForumSharedProps, ForumViewer } from '@/components/forum/types'

// The signed-in user, or null for a signed-out visitor.
export function useViewer(): ForumViewer | null {
  return usePage<ForumSharedProps & Record<string, unknown>>().props.viewer
}
