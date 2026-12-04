import React from 'react'
import * as Skeleton from '../components'
import { randomIntBetween } from '@/utils/random-int-between'
import { repeatComponents } from '@/utils/repeatComponents'

export function ExerciseListSkeleton() {
  return (
    <Skeleton.Wrapper className="lg-container container">
      <Tools />
      <ExerciseCards />
    </Skeleton.Wrapper>
  )
}

// The same row, grid and card frame as the loaded list, so the page doesn't jump when it loads
function Tools() {
  return (
    <div className="exercise-list-tools">
      <Skeleton.Line
        className="exercise-list-skeleton-search"
        style={{ height: 48 }}
      />
      <Skeleton.Line
        className="exercise-list-skeleton-filters"
        style={{ height: 48 }}
      />
    </div>
  )
}

function ExerciseCards() {
  return (
    <div className="exercises">
      {repeatComponents({
        times: 4,
        render(index) {
          return <ExerciseCard key={index} />
        },
      })}
    </div>
  )
}

function ExerciseCard() {
  return (
    <div className="exercise-list-skeleton-card">
      <Skeleton.Shape shape="circle" style={{ width: 72, height: 72 }} />
      <div className="flex flex-col w-100">
        <Skeleton.Line
          className="mb-8"
          style={{
            width: `${randomIntBetween(10, 18)}ch`,
            height: '1.3em',
          }}
        />
        <Skeleton.Text lines={2} />
      </div>
    </div>
  )
}
