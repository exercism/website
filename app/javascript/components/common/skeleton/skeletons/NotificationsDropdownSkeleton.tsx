import React from 'react'
import { SkeletonShape } from '../components/SkeletonShape'
import { SkeletonLoader } from '../components/SkeletonLoader'

export function NotificationsDropdownSkeleton() {
  return (
    <SkeletonLoader>
      {/* The same size and shape as the bell it stands in for
          (notification.css). */}
      <SkeletonShape
        shape="rect"
        className="c-notification-skeleton"
        style={{
          borderRadius: '10px',
          height: '36px',
          width: '36px',
        }}
      />
    </SkeletonLoader>
  )
}
