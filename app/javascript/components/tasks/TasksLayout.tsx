import React, { type ReactNode } from 'react'
import { Toaster } from 'react-hot-toast'
import { useToastOffset } from '@/hooks/forum/use-toast-offset'
import { tasksPath, NO_FILTERS } from '@/utils/tasks/urls'
import { localePrefix } from '@/utils/forum/urls'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import forumStyles from '@/components/forum/layout/ForumLayout.module.css'
import theme from '@/components/forum/layout/ForumTheme.module.css'
import { TasksIcon } from './icons'
import styles from './TasksLayout.module.css'

const TOAST_OPTIONS = {
  duration: 3000,
  className: forumStyles.toast,
  success: {
    className: `${forumStyles.toast} ${forumStyles.toastSuccess}`,
    iconTheme: { primary: 'var(--successColor)', secondary: '#fff' },
  },
  error: {
    className: `${forumStyles.toast} ${forumStyles.toastError}`,
    iconTheme: { primary: 'var(--forum-red)', secondary: '#fff' },
  },
}

// The Tasks page in the forum's style: its palette, the row with the page's
// name, and its toasts.
//
// This must stay a function declaration, because Inertia calls an arrow
// function to ask it for a layout.
export function TasksLayout({ children }: { children: ReactNode }) {
  const { t } = useAppTranslation('components/tasks/TasksLayout.tsx')
  const toastOffset = useToastOffset()

  return (
    <div className={theme.theme}>
      <div className={forumStyles.crumbs}>
        <div className={`lg-container ${forumStyles.crumbsRow}`}>
          <a href={tasksPath(NO_FILTERS)} className={forumStyles.name}>
            <TasksIcon />
            {t('tasks')}
          </a>
          <a
            href={`${localePrefix()}/contributing`}
            className={styles.contributing}
          >
            {t('contributing')}
          </a>
        </div>
      </div>
      <div className={`lg-container ${forumStyles.main}`}>{children}</div>
      <Toaster
        position="bottom-center"
        toastOptions={TOAST_OPTIONS}
        containerStyle={{ bottom: toastOffset }}
      />
    </div>
  )
}
