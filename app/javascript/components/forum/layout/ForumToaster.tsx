import React from 'react'
import { Toaster } from 'react-hot-toast'
import { useToastOffset } from '@/hooks/forum/use-toast-offset'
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

// The forum's toasts, which the moderation pages show too: at the bottom
// center, and above the site footer when it is in view (useToastOffset). The
// container carries the forum's colours, so they look the same on any page.
export function ForumToaster(): JSX.Element {
  const toastOffset = useToastOffset()

  return (
    <Toaster
      position="bottom-center"
      toastOptions={TOAST_OPTIONS}
      containerClassName={theme.theme}
      containerStyle={{ bottom: toastOffset }}
    />
  )
}
