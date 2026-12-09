import React from 'react'
import { Tooltip } from '@/components/misc/Tooltip'
import { Icon } from '@/components/common/Icon'
import { useReducedMotion } from '@/hooks/use-reduced-motion'

export type HoverCardAnimation =
  | 'wiggle'
  | 'flip'
  | 'sweep-up'
  | 'gem-pulse'
  | 'peek'

export type HoverCardDetails = {
  icon: string
  // A CSS background, such as a colour or a gradient.
  tint: string
  animation: HoverCardAnimation
  title: string
  subtitle?: string
  description: string
  fact: string
  confetti?: boolean
}

const CONFETTI_COLORS = ['#FF9BD2', '#FFD66B', '#7FE3C8', '#9F8CFF']
const CONFETTI = Array.from({ length: 14 }, (_, i) => {
  const angle = (i / 14) * Math.PI * 2
  const distance = 50 + (i % 3) * 18

  return {
    background: CONFETTI_COLORS[i % 4],
    '--dx': `${Math.cos(angle) * distance}px`,
    '--dy': `${Math.sin(angle) * distance}px`,
    animationDelay: `${(i % 4) * 30}ms`,
  } as React.CSSProperties
})

export function HoverCard({
  children,
  ...details
}: HoverCardDetails & { children: React.ReactElement }): JSX.Element {
  const reducedMotion = useReducedMotion()

  return (
    <Tooltip
      content={<HoverCardContent {...details} />}
      followCursor={false}
      delay={200}
      arrow
      arrowColor="var(--backgroundColorA)"
      arrowBorderColor="var(--borderColor6)"
      openDuration={reducedMotion ? 0 : undefined}
      closeDuration={reducedMotion ? 0 : undefined}
    >
      {children}
    </Tooltip>
  )
}

function HoverCardContent({
  icon,
  tint,
  animation,
  title,
  subtitle,
  description,
  fact,
  confetti,
}: HoverCardDetails): JSX.Element {
  return (
    <div className={`c-hover-card --${animation}`}>
      {confetti ? (
        <span className="confetti">
          {CONFETTI.map((style, i) => (
            <i key={i} style={style} />
          ))}
        </span>
      ) : null}
      <div className="top">
        <span className="icon" style={{ background: tint }}>
          <Icon icon={icon} alt="" />
        </span>
        <div>
          <strong>{title}</strong>
          {subtitle ? <span className="subtitle">{subtitle}</span> : null}
        </div>
      </div>
      <p>{description}</p>
      <div className="fact">{fact}</div>
    </div>
  )
}
