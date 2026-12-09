import React, { useState } from 'react'
import { GraphicalIcon, ProminentLink } from '../common'
import { UserAvatar } from '../user-identity/UserAvatar'
import { Testimonial } from '../types'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { Trans } from 'react-i18next'

// i18n-key-prefix: testimonialsSummary
// i18n-namespace: components/profile

type Props = {
  handle: string
  numTestimonials: number
  numSolutionsMentored: number
  numStudentsHelped: number
  numTestimonialsReceived: number
  testimonials: readonly Testimonial[]
  links: {
    all: string
  }
}
export default function TestimonialsSummary({
  handle,
  numSolutionsMentored,
  numStudentsHelped,
  numTestimonialsReceived,
  testimonials,
  links,
}: Props): JSX.Element | null {
  const { t } = useAppTranslation('components/profile')
  const [currentTestimonial, setCurrentTestimonial] = useState(testimonials[0])

  if (!currentTestimonial) {
    return null
  }

  return (
    <section className="testimonials-section">
      <div className="md-container container">
        <header className="section-header">
          <GraphicalIcon icon="testimonials" hex />
          <h2>{t('testimonialsSummary.testimonials')}</h2>
          <hr className="c-divider" />
        </header>
        <div className="testimonials">
          <div className="stats">
            <div className="stat">
              <div className="number">
                {numSolutionsMentored.toLocaleString()}
              </div>
              <div className="metric">
                {t('testimonialsSummary.solutionsMentored')}
              </div>
            </div>
            <div className="stat">
              <div className="number">{numStudentsHelped.toLocaleString()}</div>
              <div className="metric">
                {t('testimonialsSummary.studentsHelped')}
              </div>
            </div>
            <div className="stat">
              <div className="number">
                {numTestimonialsReceived.toLocaleString()}
              </div>
              <div className="metric">
                {t('testimonialsSummary.testimonialsReceived')}
              </div>
            </div>
          </div>
          <div className="testimonial">{currentTestimonial.content}</div>
          <div className="stars">
            <GraphicalIcon icon="gold-star" />
            <GraphicalIcon icon="gold-star" />
            <GraphicalIcon icon="gold-star" />
            <GraphicalIcon icon="gold-star" />
            <GraphicalIcon icon="gold-star" />
            <GraphicalIcon icon="gold-star" />
          </div>
          <div className="bylines">
            {testimonials.map((testimonial, i) => {
              const classNames = [
                'byline',
                testimonial === currentTestimonial ? 'active' : 'unactive',
              ].filter((className) => className.length > 0)

              return (
                <button
                  type="button"
                  onClick={() => setCurrentTestimonial(testimonials[i])}
                  className={classNames.join(' ')}
                  key={i}
                >
                  <UserAvatar handle={testimonial.student.handle} />
                  <div className="info">
                    <div className="student">{testimonial.student.handle}</div>
                    <div className="mentored-by">
                      {t('testimonialsSummary.mentoredBy')}&nbsp;
                      {handle}
                    </div>
                    <div className="exercise">
                      <Trans
                        ns="components/profile"
                        i18nKey="testimonialsSummary.exerciseInTrack"
                        values={{
                          exercise: testimonial.exercise.title,
                          track: testimonial.track.title,
                        }}
                        components={{
                          exercise: <strong />,
                          trackName: <strong />,
                        }}
                      />
                    </div>
                  </div>
                </button>
              )
            })}
          </div>
        </div>
        {links.all ? (
          <ProminentLink
            link={links.all}
            text={t('testimonialsSummary.seeAllOfHandleTestimonials', {
              handle,
            })}
          />
        ) : null}
      </div>
    </section>
  )
}
