import React, { type ReactNode } from 'react'
import { usePage } from '@inertiajs/react'
import { Toaster } from 'react-hot-toast'
import { NewThreadModal } from '../composer/NewThreadModal'
import { ReplyDock } from '../composer/ReplyDock'
import { Breadcrumbs } from './Breadcrumbs'
import { useForumCrumbs } from './use-forum-crumbs'
import styles from './ForumLayout.module.css'
import theme from './ForumTheme.module.css'

// Inertia keeps this mounted between forum pages, so the reply dock and what
// is written in it stay open.
export function ForumLayout({ children }: { children: ReactNode }) {
  const crumbs = useForumCrumbs()
  const { component } = usePage()
  // The thread list's cards show where you are, and the new-thread page is only
  // there for a moment, before its modal opens over the list.
  const hasCrumbs =
    component !== 'Forum/Threads/Index' && component !== 'Forum/Threads/New'

  return (
    <div className={theme.theme}>
      {hasCrumbs && (
        <div className={styles.crumbs}>
          <Breadcrumbs crumbs={crumbs} className="lg-container" />
        </div>
      )}
      <div className={`lg-container ${styles.main}`}>{children}</div>
      <ReplyDock />
      <NewThreadModal />
      <Toaster position="top-center" toastOptions={{ duration: 4000 }} />
    </div>
  )
}

export const forumLayout = (page: ReactNode) => (
  <ForumLayout>{page}</ForumLayout>
)
