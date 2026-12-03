import React from 'react'
import { GraphicalIcon } from '@/components/common/GraphicalIcon'

export function LoadingSpinner({ label }: { label: string }) {
  return (
    <div className="flex justify-center p-16" role="status" aria-label={label}>
      <GraphicalIcon
        icon="spinner"
        className="animate-spin-slow"
        width={28}
        height={28}
      />
    </div>
  )
}
