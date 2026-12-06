import React from 'react'
import { usePage } from '@inertiajs/react'
import { AdminNav, type AdminNavProps } from './AdminNav'
import { Flash, FlashProvider } from './Flash'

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
    <FlashProvider>
      <div className="c-admin-layout">
        <div className="lg-container">
          <AdminNav {...adminNav} />
          <main className="c-admin-content">
            <Flash />
            {children}
          </main>
        </div>
      </div>
    </FlashProvider>
  )
}
