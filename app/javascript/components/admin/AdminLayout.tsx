import React from 'react'
import { usePage } from '@inertiajs/react'
import { AdminNav, type AdminNavProps } from './AdminNav'
import { ForumToaster } from '@/components/forum/layout/ForumToaster'

// The admin section's layout for pages rendered with Inertia: the sidebar,
// with the page beside it. It matches layouts/admin.html.haml. The controller
// passes the sidebar as the adminNav prop.
export function AdminLayout({
  children,
}: {
  children: React.ReactNode
}): JSX.Element {
  const { adminNav } = usePage<{ adminNav: AdminNavProps }>().props

  return (
    <div className="c-admin-layout">
      <div className="lg-container">
        <AdminNav {...adminNav} />
        <main className="c-admin-content">{children}</main>
      </div>
      {/* What the last action did, as the forum's toasts say it. */}
      <ForumToaster />
    </div>
  )
}
