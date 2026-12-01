import React from 'react'
import { assembleClassNames } from '@/utils/assemble-classnames'

export function StaticTooltip({
  text,
  className,
  style,
}: {
  text: string
  className?: string
  style?: React.CSSProperties | undefined
}) {
  return (
    <div
      style={style}
      className={assembleClassNames(
        'absolute left-1/2 -top-10 py-4 px-8 -translate-x-1/2 -translate-y-[100%] hidden group-hover:block bg-gray-800 text-[#fafaff] text-sm rounded shadow-lg',
        className
      )}
      role="tooltip"
    >
      {text}
    </div>
  )
}
