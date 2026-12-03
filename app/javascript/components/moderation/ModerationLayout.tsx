import React from 'react'
import { AdminLayout } from '@/components/admin/AdminLayout'
import { useModerationUpdates } from '@/hooks/moderation/use-moderation-updates'

// Every moderation page sets `layout = ModerationLayout`. Inertia keeps the
// layout mounted between those pages, so the connection that brings live
// updates stays open.
//
// This must stay a function declaration. Inertia calls an arrow function to
// ask it for a layout, and renders a function declaration as the layout.
export function ModerationLayout({
  children,
}: {
  children: React.ReactNode
}): JSX.Element {
  useModerationUpdates()

  return <AdminLayout>{children}</AdminLayout>
}
