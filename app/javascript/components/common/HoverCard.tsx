import React, { useEffect } from 'react'
import { Tooltip, type TooltipProps } from '@/components/misc/Tooltip'
import { Icon, iconUrl } from '@/components/common/Icon'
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

const TRANSITION: TooltipProps['transition'] = {
  initial: { opacity: 0, transform: 'translateY(6px) scale(0.96)' },
  common: ({ side }) => ({
    transformOrigin: side === 'bottom' ? '50% 0' : '50% 100%',
    transitionDuration: '150ms, 200ms',
    transitionTimingFunction: 'ease, cubic-bezier(0.3, 1.5, 0.5, 1)',
  }),
}

// Icons already requested on this page. The card's icon animates when the card
// opens, so it has to be loaded by then.
const preloadedIcons = new Set<string>()

function preloadIcon(icon: string): void {
  const url = iconUrl(icon)
  if (preloadedIcons.has(url)) return

  preloadedIcons.add(url)
  new Image().src = url
}

export function HoverCard({
  children,
  ...details
}: HoverCardDetails & { children: React.ReactElement }): JSX.Element {
  const reducedMotion = useReducedMotion()

  useEffect(() => preloadIcon(details.icon), [details.icon])

  return (
    <Tooltip
      content={<HoverCardContent {...details} />}
      followCursor={false}
      delay={200}
      distance={12}
      arrow
      arrowColor="var(--backgroundColorA)"
      arrowBorderColor="var(--borderColorHoverCard)"
      transition={reducedMotion ? undefined : TRANSITION}
      openDuration={reducedMotion ? 0 : 200}
      closeDuration={reducedMotion ? 0 : 200}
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
    </div>
  )
}
