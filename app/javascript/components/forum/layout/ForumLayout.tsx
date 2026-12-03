import React, { type ReactNode } from 'react'
import { Toaster } from 'react-hot-toast'
import { NewThreadModal } from '../composer/NewThreadModal'
import { ReplyDock } from '../composer/ReplyDock'
import { ForumBar } from './ForumBar'
import styles from './ForumLayout.module.css'

// Inertia keeps this mounted between forum pages, so the reply dock and what
// is written in it stay open.
export function ForumLayout({ children }: { children: ReactNode }) {
  return (
    <>
      <ForumBar />
      <div className={`lg-container ${styles.main}`}>{children}</div>
      <ReplyDock />
      <NewThreadModal />
      <Toaster position="top-center" toastOptions={{ duration: 4000 }} />
    </>
  )
}

export const forumLayout = (page: ReactNode) => (
  <ForumLayout>{page}</ForumLayout>
)
