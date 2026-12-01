import React, { useEffect } from 'react'
import { scrollIntoView } from '@/utils/scroll-into-view'

// The React version of ViewComponents::AboutNav, for the about pages that
// render through Inertia. Keep the two in step until every about page has moved.
export type AboutNavSection =
  | 'about'
  | 'impact'
  | 'team'
  | 'individualSupporters'
  | 'partners'

export type AboutNavProps = {
  copy: {
    aboutExercism: string
    ourImpact: string
    team: string
    supporters: string
    partners: string
  }
  links: Record<AboutNavSection, string>
}

export function AboutNav({
  copy,
  links,
  selected,
}: AboutNavProps & { selected: AboutNavSection }): JSX.Element {
  // On a narrow screen the nav scrolls sideways, so bring the selected tab into view.
  useEffect(() => scrollIntoView(), [])

  const items: [AboutNavSection, string][] = [
    ['about', copy.aboutExercism],
    ['impact', copy.ourImpact],
    ['team', copy.team],
    ['individualSupporters', copy.supporters],
    ['partners', copy.partners],
  ]

  return (
    <div className="c-about-nav">
      <div className="lg-container container">
        <ul data-scrollable-container="true">
          {items.map(([section, title]) => (
            <li
              key={section}
              className={section === selected ? 'selected' : undefined}
              data-scroll-into-view={section === selected ? 'X' : undefined}
            >
              <a href={links[section]}>{title}</a>
            </li>
          ))}
        </ul>
      </div>
    </div>
  )
}
