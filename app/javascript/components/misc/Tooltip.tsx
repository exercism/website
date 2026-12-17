import React, {
  cloneElement,
  isValidElement,
  useEffect,
  useLayoutEffect,
  useMemo,
  useRef,
  useState,
} from 'react'
import {
  useFloating,
  autoUpdate,
  offset,
  flip,
  shift,
  arrow as arrowMiddleware,
  useHover,
  useFocus,
  useDismiss,
  useRole,
  useClientPoint,
  useInteractions,
  useMergeRefs,
  useTransitionStyles,
  safePolygon,
  FloatingPortal,
  FloatingArrow,
  type FloatingContext,
  type Placement,
  type Side,
  type UseTransitionStylesProps,
} from '@floating-ui/react'

export type TooltipProps = {
  content: React.ReactNode
  // The element the tooltip points at. It must accept a ref, so pass a DOM
  // element or a component that forwards its ref.
  children?: React.ReactElement
  // An element outside React to point at, used instead of children.
  reference?: HTMLElement | null
  placement?: Placement
  // Lets the pointer move into the tooltip, for content with links or buttons.
  interactive?: boolean
  disabled?: boolean
  // Moves the tooltip sideways to stay above the pointer, or with 'both' to
  // sit just above the pointer wherever it is.
  followCursor?: boolean | 'both'
  // Shows the tooltip from props instead of on hover and focus.
  open?: boolean
  // How long the pointer must stay on or off the reference before the
  // tooltip opens or closes, in milliseconds.
  delay?: number
  // The gap between the reference and the tooltip, in pixels.
  distance?: number
  openDuration?: number
  closeDuration?: number
  // Replaces the default fade and slide as the tooltip opens and closes.
  transition?: Pick<UseTransitionStylesProps, 'initial' | 'common'>
  arrow?: boolean
  arrowColor?: string
  // Draws a square arrow turned to a point, with this outline on its two outer
  // sides. It sits over the tooltip's own border, so the tooltip and arrow
  // share one outline.
  arrowBorderColor?: string
  // The rounded arrow's colours. A stroke outlines the arrow, for a tooltip with
  // a border, and the arrow then overlaps that border so it joins the tooltip.
  arrowColors?: { fill: string; stroke?: string }
  // Called when the tooltip opens or closes.
  onOpenChange?: (open: boolean) => void
  // Called with the tooltip element when it opens and each time its content
  // changes, such as when fetched HTML arrives.
  onContentChange?: (element: HTMLElement) => void
}

export type GenericTooltipProps = TooltipProps & { className?: string }

const OFFSET = 10
const DELAY = 100
const OPEN_DURATION = 300
const CLOSE_DURATION = 250

// The tooltip starts 5px towards its reference and fades in as it moves out.
const SHIFT: Record<Side, string> = {
  top: 'translateY(5px)',
  bottom: 'translateY(-5px)',
  left: 'translateX(5px)',
  right: 'translateX(-5px)',
}

const SQUARE_ARROW_SIZE = 12

// The side of the tooltip the arrow sits on, and how far to turn the square so
// its outlined corner points at the reference.
const SQUARE_ARROW: Record<Side, { side: Side; rotate: number }> = {
  top: { side: 'bottom', rotate: 45 },
  bottom: { side: 'top', rotate: 225 },
  left: { side: 'right', rotate: -45 },
  right: { side: 'left', rotate: 135 },
}

// Tippy's rounded arrow, 16 wide and 6 tall, pointing up. FloatingArrow draws
// a custom path in a 16 by 16 box and turns it to face the reference, so the
// path sits at the bottom of that box, touching the tooltip's edge.
const ARROW_PATH =
  'M0 16s1.796-.013 4.67-3.615C5.851 10.9 6.93 10.006 8 10c1.07-.006 2.148.887 3.343 2.385C14.233 16.005 16 16 16 16H0z'

// The same colours as .c-generic-tooltip.
const GENERIC_ARROW_COLORS = {
  fill: 'var(--backgroundColorA)',
  stroke: 'var(--borderColorTooltip)',
}

export const Tooltip = ({
  content,
  children,
  reference,
  placement = 'top',
  interactive = false,
  disabled = false,
  followCursor = true,
  open: controlledOpen,
  delay = DELAY,
  distance = OFFSET,
  openDuration = OPEN_DURATION,
  closeDuration = CLOSE_DURATION,
  transition,
  arrow = false,
  arrowColor = GENERIC_ARROW_COLORS.fill,
  arrowBorderColor,
  arrowColors = { fill: arrowColor, stroke: GENERIC_ARROW_COLORS.stroke },
  onOpenChange,
  onContentChange,
}: TooltipProps): JSX.Element => {
  const [uncontrolledOpen, setUncontrolledOpen] = useState(false)
  const isControlled = controlledOpen !== undefined
  const open = !disabled && (isControlled ? controlledOpen : uncontrolledOpen)
  const interactionsEnabled = !disabled && !isControlled

  const [arrowElement, setArrowElement] = useState<Element | null>(null)
  const { refs, floatingStyles, context } = useFloating({
    open,
    onOpenChange: setUncontrolledOpen,
    placement,
    middleware: [
      offset(distance),
      flip(),
      shift({ padding: 5 }),
      arrow ? arrowMiddleware({ element: arrowElement }) : null,
    ],
    whileElementsMounted: autoUpdate,
  })

  const { getReferenceProps, getFloatingProps } = useInteractions([
    useHover(context, {
      enabled: interactionsEnabled,
      delay,
      handleClose: interactive ? safePolygon() : null,
    }),
    useFocus(context, { enabled: interactionsEnabled }),
    useDismiss(context, { enabled: interactionsEnabled, referencePress: true }),
    useRole(context, { role: 'tooltip', enabled: !interactive }),
    useClientPoint(context, {
      enabled: followCursor !== false,
      axis: followCursor === 'both' ? 'both' : 'x',
    }),
  ])

  const { isMounted, styles: transitionStyles } = useTransitionStyles(context, {
    duration: { open: openDuration, close: closeDuration },
    initial:
      transition?.initial ??
      (({ side }) => ({ opacity: 0, transform: SHIFT[side] })),
    common: transition?.common,
  })

  useLayoutEffect(() => {
    if (reference) refs.setReference(reference)
  }, [reference, refs])
  useNativeReferenceProps(reference, getReferenceProps)
  useContentObserver(refs.floating, isMounted, onContentChange)
  useOpenChangeCallback(open, onOpenChange)

  const child = isValidElement<Record<string, unknown>>(children)
    ? children
    : null
  // React 19 passes ref as a normal prop.
  const childRef = child?.props.ref as React.Ref<Element> | undefined
  const referenceRef = useMergeRefs([refs.setReference, childRef])

  const hasContent = content !== null && content !== undefined && content !== ''
  const tooltip =
    isMounted && hasContent ? (
      <div
        ref={refs.setFloating}
        style={{
          ...floatingStyles,
          zIndex: 9999,
          // Clicks pass through a tooltip unless it is interactive and open,
          // so it never covers the element underneath, even while fading out.
          // An open interactive tooltip always takes the pointer, even inside
          // a parent with pointer-events: none (such as the concept map).
          pointerEvents: interactive && open ? 'auto' : 'none',
        }}
        {...getFloatingProps()}
      >
        <div style={transitionStyles}>
          {content}
          {arrow ? (
            arrowBorderColor ? (
              <SquareArrow
                ref={setArrowElement}
                context={context}
                color={arrowColor}
                borderColor={arrowBorderColor}
              />
            ) : (
              <FloatingArrow
                ref={setArrowElement}
                context={context}
                width={16}
                height={6}
                d={ARROW_PATH}
                fill={arrowColors.fill}
                stroke={arrowColors.stroke}
                strokeWidth={arrowColors.stroke ? 1 : 0}
                style={
                  arrowColors.stroke
                    ? { [context.placement.split('-')[0]]: 'calc(100% - 1px)' }
                    : undefined
                }
              />
            )
          ) : null}
        </div>
      </div>
    ) : null

  return (
    <>
      {child
        ? cloneElement(
            child,
            getReferenceProps({ ...child.props, ref: referenceRef })
          )
        : null}
      {/* Interactive tooltips sit next to their reference so the keyboard
      reaches their links straight after it. */}
      {interactive ? tooltip : <FloatingPortal>{tooltip}</FloatingPortal>}
    </>
  )
}

export const GenericTooltip = ({
  className,
  content,
  ...props
}: GenericTooltipProps): JSX.Element => {
  return (
    <Tooltip
      arrow
      {...props}
      content={
        <div className={['c-generic-tooltip', className].join(' ').trim()}>
          {content}
        </div>
      }
    />
  )
}

function SquareArrow({
  ref,
  context,
  color,
  borderColor,
}: {
  ref: React.Ref<HTMLDivElement>
  context: FloatingContext
  color: string
  borderColor: string
}): JSX.Element {
  const { side, rotate } = SQUARE_ARROW[context.placement.split('-')[0] as Side]
  const { x, y } = context.middlewareData.arrow ?? {}
  const border = `1px solid ${borderColor}`

  return (
    <div
      ref={ref}
      style={{
        position: 'absolute',
        left: x ?? '',
        top: y ?? '',
        [side]: -SQUARE_ARROW_SIZE / 2,
        width: SQUARE_ARROW_SIZE,
        height: SQUARE_ARROW_SIZE,
        background: color,
        borderRight: border,
        borderBottom: border,
        transform: `rotate(${rotate}deg)`,
      }}
    />
  )
}

// A reference element rendered outside React gets no React props, so attach
// the handlers Floating UI provides as native listeners instead.
function useNativeReferenceProps(
  reference: HTMLElement | null | undefined,
  getReferenceProps: () => Record<string, unknown>
) {
  const props = useMemo(() => getReferenceProps(), [getReferenceProps])

  useEffect(() => {
    if (!reference) return

    const cleanups: (() => void)[] = []
    for (const [key, value] of Object.entries(props)) {
      if (typeof value === 'function' && key.startsWith('on')) {
        const capture = key.endsWith('Capture')
        const type = nativeEventType(key.slice(2, capture ? -7 : undefined))
        const listener = (event: Event) => value(asReactEvent(event))
        reference.addEventListener(type, listener, capture)
        cleanups.push(() =>
          reference.removeEventListener(type, listener, capture)
        )
      } else if (typeof value === 'string' && key.startsWith('aria-')) {
        reference.setAttribute(key, value)
        cleanups.push(() => reference.removeAttribute(key))
      }
    }

    return () => cleanups.forEach((cleanup) => cleanup())
  }, [reference, props])
}

// React's onFocus and onBlur bubble, like the native focusin and focusout.
function nativeEventType(reactName: string): string {
  if (reactName === 'Focus') return 'focusin'
  if (reactName === 'Blur') return 'focusout'

  return reactName.toLowerCase()
}

// Floating UI's handlers read nativeEvent, which only React events have.
function asReactEvent(event: Event): Event {
  return new Proxy(event, {
    get(target, property) {
      if (property === 'nativeEvent') return target

      const value = Reflect.get(target, property, target)
      return typeof value === 'function' ? value.bind(target) : value
    },
  })
}

function useOpenChangeCallback(
  open: boolean,
  onOpenChange: ((open: boolean) => void) | undefined
) {
  const callbackRef = useRef(onOpenChange)
  callbackRef.current = onOpenChange
  const wasOpen = useRef(open)

  useEffect(() => {
    if (wasOpen.current === open) return

    wasOpen.current = open
    callbackRef.current?.(open)
  }, [open])
}

function useContentObserver(
  floating: React.MutableRefObject<HTMLElement | null>,
  isMounted: boolean,
  onContentChange: ((element: HTMLElement) => void) | undefined
) {
  const callbackRef = useRef(onContentChange)
  callbackRef.current = onContentChange

  const enabled = onContentChange !== undefined
  useEffect(() => {
    const element = floating.current
    if (!enabled || !isMounted || !element) return

    const notify = () => callbackRef.current?.(element)
    notify()
    const observer = new MutationObserver(notify)
    observer.observe(element, { childList: true, subtree: true })

    return () => observer.disconnect()
  }, [floating, enabled, isMounted])
}
