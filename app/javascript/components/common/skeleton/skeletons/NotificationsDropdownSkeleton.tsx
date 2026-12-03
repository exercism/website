import React from 'react'
import { SkeletonShape } from '../components/SkeletonShape'
import { SkeletonLoader } from '../components/SkeletonLoader'

export function NotificationsDropdownSkeleton() {
  return (
    <SkeletonLoader>
      {/* The header spaces this like the bell it stands in for
          (site-header.css), so it sits where the bell will appear at every
          width. */}
      <SkeletonShape
        shape="rect"
        className="c-notification-skeleton"
        style={{
          borderRadius: '8px',
          height: '37px',
          width: '41px',
        }}
      />
    </SkeletonLoader>
  )
}
