import React, { type ReactNode } from 'react'
import { Link, usePage } from '@inertiajs/react'
import { Toaster } from 'react-hot-toast'
import { NewThreadModal } from '../composer/NewThreadModal'
import { ReplyDock } from '../composer/ReplyDock'
import { useForumCrumbs } from '@/hooks/forum/use-forum-crumbs'
import { useForumShortcuts } from '@/hooks/forum/use-forum-shortcuts'
import { GoHint } from './GoHint'
import { useToastOffset } from '@/hooks/forum/use-toast-offset'
import { forumPath } from '@/utils/forum/urls'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { MessagesIcon } from '../icons'
import { Breadcrumbs } from './Breadcrumbs'
import { ForumActions } from './ForumActions'
import { ShortcutsModal } from './ShortcutsModal'
import styles from './ForumLayout.module.css'
import theme from './ForumTheme.module.css'

// The icons are in the same green and red as the rest of the forum.
const TOAST_OPTIONS = {
  duration: 3000,
  className: styles.toast,
  success: {
    className: `${styles.toast} ${styles.toastSuccess}`,
    iconTheme: { primary: 'var(--successColor)', secondary: '#fff' },
  },
  error: {
    className: `${styles.toast} ${styles.toastError}`,
    iconTheme: { primary: 'var(--forum-red)', secondary: '#fff' },
  },
}

// Every forum page sets `layout = ForumLayout`. Inertia keeps it mounted
// between those pages, so the reply dock and what is written in it stay open.
//
// This must stay a function declaration. Inertia calls an arrow function to
// ask it for a layout, and renders a function declaration as the layout.
export function ForumLayout({ children }: { children: ReactNode }) {
  const { t } = useAppTranslation('components/forum/layout/ForumLayout.tsx')
  const crumbs = useForumCrumbs()
  const shortcuts = useForumShortcuts()
  const toastOffset = useToastOffset()
  const { component } = usePage()
  // The thread list's cards show where you are. The new-thread page is only
  // there for a moment, before its modal opens over the list.
  const hasCrumbs =
    component !== 'Forum/Threads/Index' && component !== 'Forum/Threads/New'

  return (
    <div className={theme.theme}>
      <div className={styles.crumbs}>
        <div className={`lg-container ${styles.crumbsRow}`}>
          {hasCrumbs ? (
            <Breadcrumbs crumbs={crumbs} />
          ) : (
            <Link href={forumPath()} className={styles.name}>
              <MessagesIcon />
              {t('communityForum')}
            </Link>
          )}
          {/* The search page has its own search. */}
          {component !== 'Forum/Search/Index' && (
            <ForumActions className={styles.actions} />
          )}
        </div>
      </div>
      <div className={`lg-container ${styles.main}`}>{children}</div>
      <ReplyDock />
      <NewThreadModal />
      <ShortcutsModal {...shortcuts} />
      <GoHint isShown={shortcuts.isGoPending} />
      {/* Above the site footer when it is in view (useToastOffset). */}
      <Toaster
        position="bottom-center"
        toastOptions={TOAST_OPTIONS}
        containerStyle={{ bottom: toastOffset }}
      />
    </div>
  )
}
