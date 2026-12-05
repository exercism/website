import React, { useEffect, useRef, useState } from 'react'
import { ConceptTooltip } from '../tooltips'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import i18n from '@/i18n/i18n'

import { IConcept, ConceptStatus, ExerciseData } from './concept-map-types'

import { emitConceptElement } from './helpers/concept-element-svg-handler'
import {
  addVisibilityListener,
  removeVisibilityListener,
  Visibility,
} from './helpers/concept-visibility-handler'
import { PureExerciseStatusBar } from './ExerciseStatusBar'
import { ConceptIcon } from '../common/ConceptIcon'
import { Tooltip } from '../misc/Tooltip'

type ConceptProps = IConcept & {
  handleEnter: () => void
  handleLeave: () => void
  status: ConceptStatus
  exercisesData: ExerciseData[]
  isActive: boolean
}

export const Concept = ({
  slug,
  name,
  webUrl,
  tooltipUrl,
  handleEnter,
  handleLeave,
  status,
  exercisesData,
  isActive,
}: ConceptProps): JSX.Element => {
  const { t } = useAppTranslation('components/concept-map')
  const isLocked = status === 'locked'
  // sets the initial visibility, to avoid the flash of unstyled content
  const [visibility, setVisibility] = useState<Visibility>('hidden')

  // reference to the concept card
  const conceptRef = useRef(null)

  // The concept stays highlighted while the pointer is over its card or its
  // tooltip, so moving onto the tooltip keeps the map focused on it.
  const [isHovered, setIsHovered] = useState(false)
  const [isTooltipOpen, setIsTooltipOpen] = useState(false)
  const isHighlighted = isHovered || isTooltipOpen
  const wasHighlighted = useRef(false)

  useEffect(() => {
    if (wasHighlighted.current === isHighlighted) return

    wasHighlighted.current = isHighlighted
    if (isHighlighted) {
      handleEnter()
    } else {
      handleLeave()
    }
  }, [isHighlighted, handleEnter, handleLeave])

  useEffect(() => {
    const current = conceptRef.current
    emitConceptElement(slug, current)
    addVisibilityListener(setVisibility)
    return () => {
      emitConceptElement(slug)
      removeVisibilityListener(setVisibility)
    }
  }, [slug, conceptRef])

  // Build the class list
  const classes: string[] = ['card']
  classes.push(status)
  if (isActive) {
    classes.push('active')
  }
  if (visibility === 'hidden') {
    classes.push('hidden')
  }

  // The whole card is the hover area for the tooltip. Unlocked cards are also
  // clickable all over, through the stretched title link (see concept-map.css).
  return (
    <div role="presentation">
      <Tooltip
        content={<ConceptTooltip endpoint={tooltipUrl} />}
        placement="bottom"
        followCursor={false}
        closeDuration={0}
        interactive
        arrow
        arrowColors={{
          fill: 'var(--backgroundColorA)',
          stroke: 'var(--borderColorCard)',
        }}
        onOpenChange={setIsTooltipOpen}
      >
        <div
          ref={conceptRef}
          id={conceptSlugToId(slug)}
          className={classes.join(' ')}
          data-concept-slug={slug}
          data-concept-status={status}
          onMouseEnter={() => setIsHovered(true)}
          onMouseLeave={() => setIsHovered(false)}
        >
          <a className="display" href={webUrl}>
            <ConceptIcon name={name} size="medium" />
            <span className="name" aria-label={getAriaLabel(status)}>
              {name}
            </span>
          </a>
          {!isLocked && <PureExerciseStatusBar exercisesData={exercisesData} />}
        </div>
      </Tooltip>
    </div>
  )
}

export const PureConcept = React.memo(Concept)

export function conceptSlugToId(slug: string): string {
  return `concept-${slug}`
}

const getAriaLabel = (status: ConceptStatus): string => {
  switch (status) {
    case 'available':
      return i18n.t('components/concept-map:concept.availableConcept')
    case 'learned':
      return i18n.t('components/concept-map:concept.learnedConcept')
    case 'mastered':
      return i18n.t('components/concept-map:concept.masteredConcept')
    case 'locked':
      return i18n.t('components/concept-map:concept.lockedConcept')
    default:
      return i18n.t('components/concept-map:concept.concept')
  }
}
