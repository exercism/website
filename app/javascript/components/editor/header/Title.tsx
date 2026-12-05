import React from 'react'

export const Title = ({
  trackTitle,
  exerciseTitle,
}: {
  trackTitle: string
  exerciseTitle: string
}): JSX.Element => (
  <div className="title">
    <div className="track">{trackTitle}</div>
    <div className="divider">/</div>
    <div className="exercise">{exerciseTitle}</div>
  </div>
)
