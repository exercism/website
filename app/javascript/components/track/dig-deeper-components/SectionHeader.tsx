import React from 'react'
import { GraphicalIcon } from '@/components/common'

export function SectionHeader({
  title,
  description,
  icon,
  className,
}: {
  title: string
  className?: string
  description: string
  icon: string
}): JSX.Element {
  return (
    <div className={`dig-deeper-section-header ${className ?? ''}`}>
      <div className="icon">
        <GraphicalIcon height={32} width={32} icon={icon} />
      </div>
      <div>
        <h3>{title}</h3>
        <div className="description">{description}</div>
      </div>
    </div>
  )
}
