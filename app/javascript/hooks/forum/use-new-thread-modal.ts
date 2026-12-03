import { router } from '@inertiajs/react'
import { create } from 'zustand'
import type { ForumSharedProps, NewThread } from '@/components/forum/types'
import { newThreadPath, type NewThreadDefaults } from '@/utils/forum/urls'

interface NewThreadModalStore {
  isOpen: boolean
  // What the composer starts with, when it wasn't opened from a draft.
  defaults: NewThreadDefaults
  // Undefined while loading.
  newThread?: NewThread
  close: () => void
}

/**
 * The new-thread composer over a forum page. `NewThreadModal`, in the forum's
 * layout, renders it. Closing it keeps the draft.
 */
export const useNewThreadModal = create<NewThreadModalStore>()((set) => ({
  isOpen: false,
  defaults: {},
  close: () => set({ isOpen: false, newThread: undefined }),
}))

// Opens the modal and loads what the composer needs, including the latest
// draft. If that fails, the browser goes to the new-thread page.
export function openNewThreadModal(defaults: NewThreadDefaults = {}): void {
  useNewThreadModal.setState({
    isOpen: true,
    defaults,
    newThread: undefined,
  })

  const goToPage = () => {
    window.location.assign(newThreadPath(defaults))
    return false
  }

  router.reload({
    only: ['new_thread'],
    onSuccess: (page) => {
      const { newThread } = page.props as unknown as ForumSharedProps
      useNewThreadModal.setState({ newThread })
    },
    onHttpException: goToPage,
    onNetworkError: goToPage,
  })
}
