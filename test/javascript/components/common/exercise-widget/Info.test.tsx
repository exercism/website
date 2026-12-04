import React from 'react'
import { render, screen } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import { Info } from '../../../../../app/javascript/components/common/exercise-widget/Info'
import {
  Exercise,
  SolutionForStudent,
  Track,
} from '../../../../../app/javascript/components/types'

const buildTrack = (): Track => ({
  slug: 'ruby',
  title: 'Ruby',
  iconUrl: 'https://exercism.test/track_icon',
  course: false,
  numConcepts: 0,
  numExercises: 0,
  numSolutions: 0,
  links: {
    self: 'https://exercism.test/tracks/ruby',
    exercises: 'https://exercism.test/tracks/ruby/exercises',
    concepts: 'https://exercism.test/tracks/ruby/concepts',
  },
})

const buildSolution = (
  overrides: Partial<SolutionForStudent>
): SolutionForStudent => ({
  uuid: 'uuid',
  privateUrl: 'https://exercism.test/solution',
  publicUrl: 'https://exercism.test/solution',
  status: 'started',
  mentoringStatus: 'none',
  hasNotifications: false,
  numIterations: 0,
  isOutOfDate: false,
  updatedAt: '2021-01-01T00:00:00Z',
  exercise: {
    slug: 'lasagna',
    title: "Lucian's Luscious Lasagna",
    iconUrl: 'https://exercism.test/exercise_icon',
  },
  track: {
    slug: 'ruby',
    title: 'Ruby',
    iconUrl: 'https://exercism.test/track_icon',
  },
  ...overrides,
})

test('renders has notifications when solution has notifications', async () => {
  const exercise: Exercise = {
    slug: 'lasagna',
    type: 'practice',
    title: "Lucian's Luscious Lasagna",
    iconUrl: 'https://exercism.test/exercise_icon',
    blurb: 'Tasty exercise',
    difficulty: 'easy',
    isUnlocked: true,
    isRecommended: true,
    isExternal: false,
    links: {
      self: 'https://exercism.test/exercise',
    },
  }
  const solution = buildSolution({
    status: 'completed',
    hasNotifications: true,
    numIterations: 3,
  })
  const track = buildTrack()

  render(
    <Info
      exercise={exercise}
      track={track}
      solution={solution}
      renderBlurb={false}
      isSkinny={false}
    />
  )

  expect(screen.getByText('has notifications')).toBeInTheDocument()
})

test('does not render has notifications when solution has no notifications', async () => {
  const exercise: Exercise = {
    slug: 'lasagna',
    type: 'practice',
    title: "Lucian's Luscious Lasagna",
    iconUrl: 'https://exercism.test/exercise_icon',
    blurb: 'Tasty exercise',
    difficulty: 'easy',
    isUnlocked: true,
    isRecommended: true,
    isExternal: false,
    links: {
      self: 'https://exercism.test/exercise',
    },
  }
  const solution = buildSolution({
    status: 'completed',
    hasNotifications: false,
    numIterations: 3,
  })
  const track = buildTrack()

  render(
    <Info
      exercise={exercise}
      track={track}
      solution={solution}
      renderBlurb={false}
      isSkinny={false}
    />
  )

  expect(screen.queryByText('has notifications')).not.toBeInTheDocument()
})

test('does not render has notifications when ther is no solution', async () => {
  const exercise: Exercise = {
    slug: 'lasagna',
    type: 'practice',
    title: "Lucian's Luscious Lasagna",
    iconUrl: 'https://exercism.test/exercise_icon',
    blurb: 'Tasty exercise',
    difficulty: 'easy',
    isUnlocked: true,
    isRecommended: true,
    isExternal: false,
    links: {
      self: 'https://exercism.test/exercise',
    },
  }
  const track = buildTrack()

  render(
    <Info
      exercise={exercise}
      track={track}
      renderBlurb={false}
      isSkinny={false}
    />
  )

  expect(screen.queryByText('has notifications')).not.toBeInTheDocument()
})

test('renders solution status when passed in', async () => {
  const exercise: Exercise = {
    slug: 'lasagna',
    type: 'practice',
    title: "Lucian's Luscious Lasagna",
    iconUrl: 'https://exercism.test/exercise_icon',
    blurb: 'Tasty exercise',
    difficulty: 'easy',
    isUnlocked: true,
    isRecommended: true,
    isExternal: false,
    links: {
      self: 'https://exercism.test/exercise',
    },
  }
  const solution = buildSolution({
    status: 'completed',
    hasNotifications: true,
    numIterations: 3,
  })
  const track = buildTrack()

  render(
    <Info
      exercise={exercise}
      track={track}
      solution={solution}
      renderBlurb={false}
      isSkinny={false}
    />
  )

  expect(screen.getByText('Completed')).toBeInTheDocument()
})

test('renders exercise status when there is no solution', async () => {
  const exercise: Exercise = {
    slug: 'lasagna',
    type: 'practice',
    title: "Lucian's Luscious Lasagna",
    iconUrl: 'https://exercism.test/exercise_icon',
    blurb: 'Tasty exercise',
    difficulty: 'easy',
    isUnlocked: true,
    isRecommended: true,
    isExternal: false,
    links: {
      self: 'https://exercism.test/exercise',
    },
  }
  const track = buildTrack()

  render(
    <Info
      exercise={exercise}
      track={track}
      renderBlurb={false}
      isSkinny={false}
    />
  )

  expect(screen.getByText('Recommended')).toBeInTheDocument()
})

test('renders exercise difficulty when there is no solution', async () => {
  const exercise: Exercise = {
    slug: 'lasagna',
    type: 'practice',
    title: "Lucian's Luscious Lasagna",
    iconUrl: 'https://exercism.test/exercise_icon',
    blurb: 'Tasty exercise',
    difficulty: 'easy',
    isUnlocked: true,
    isRecommended: true,
    isExternal: false,
    links: {
      self: 'https://exercism.test/exercise',
    },
  }
  const track = buildTrack()

  render(
    <Info
      exercise={exercise}
      track={track}
      renderBlurb={false}
      isSkinny={false}
    />
  )

  expect(screen.getByText('Practice: Easy')).toBeInTheDocument()
})

test('renders exercise difficulty when solution is passed in', async () => {
  const exercise: Exercise = {
    slug: 'lasagna',
    type: 'practice',
    title: "Lucian's Luscious Lasagna",
    iconUrl: 'https://exercism.test/exercise_icon',
    blurb: 'Tasty exercise',
    difficulty: 'easy',
    isUnlocked: true,
    isRecommended: true,
    isExternal: false,
    links: {
      self: 'https://exercism.test/exercise',
    },
  }
  const solution = buildSolution({
    status: 'completed',
    hasNotifications: true,
    numIterations: 3,
  })
  const track = buildTrack()

  render(
    <Info
      exercise={exercise}
      track={track}
      solution={solution}
      renderBlurb={false}
      isSkinny={false}
    />
  )

  expect(screen.getByText('Practice: Easy')).toBeInTheDocument()
})

test('renders type not difficulty if concept', async () => {
  const exercise: Exercise = {
    slug: 'lasagna',
    type: 'concept',
    title: "Lucian's Luscious Lasagna",
    iconUrl: 'https://exercism.test/exercise_icon',
    blurb: 'Tasty exercise',
    difficulty: 'easy',
    isUnlocked: true,
    isRecommended: true,
    isExternal: false,
    links: {
      self: 'https://exercism.test/exercise',
    },
  }
  const track = buildTrack()

  render(
    <Info
      exercise={exercise}
      track={track}
      renderBlurb={false}
      isSkinny={false}
    />
  )

  expect(screen.queryByText('Easy')).not.toBeInTheDocument()
  expect(screen.getByText('Learning Exercise')).toBeInTheDocument()
})

test('renders number of iterations when solution has more than 0', async () => {
  const exercise: Exercise = {
    slug: 'lasagna',
    type: 'practice',
    title: "Lucian's Luscious Lasagna",
    iconUrl: 'https://exercism.test/exercise_icon',
    blurb: 'Tasty exercise',
    difficulty: 'easy',
    isUnlocked: true,
    isRecommended: true,
    isExternal: false,
    links: {
      self: 'https://exercism.test/exercise',
    },
  }
  const solution = buildSolution({
    status: 'completed',
    hasNotifications: true,
    numIterations: 3,
  })
  const track = buildTrack()

  render(
    <Info
      exercise={exercise}
      track={track}
      solution={solution}
      renderBlurb={false}
      isSkinny={false}
    />
  )

  expect(screen.getByText('3 iterations')).toBeInTheDocument()
})

test('does not render number of iterations when solution has 0', async () => {
  const exercise: Exercise = {
    slug: 'lasagna',
    type: 'practice',
    title: "Lucian's Luscious Lasagna",
    iconUrl: 'https://exercism.test/exercise_icon',
    blurb: 'Tasty exercise',
    difficulty: 'easy',
    isUnlocked: true,
    isRecommended: true,
    isExternal: false,
    links: {
      self: 'https://exercism.test/exercise',
    },
  }
  const solution = buildSolution({
    status: 'completed',
    hasNotifications: true,
    numIterations: 0,
  })
  const track = buildTrack()

  render(
    <Info
      exercise={exercise}
      track={track}
      solution={solution}
      renderBlurb={false}
      isSkinny={false}
    />
  )

  expect(screen.queryByText('0 iterations')).not.toBeInTheDocument()
})

test('does not render number of iterations when there is no solution', async () => {
  const exercise: Exercise = {
    slug: 'lasagna',
    type: 'practice',
    title: "Lucian's Luscious Lasagna",
    iconUrl: 'https://exercism.test/exercise_icon',
    blurb: 'Tasty exercise',
    difficulty: 'easy',
    isUnlocked: true,
    isRecommended: true,
    isExternal: false,
    links: {
      self: 'https://exercism.test/exercise',
    },
  }
  const track = buildTrack()

  render(
    <Info
      exercise={exercise}
      track={track}
      renderBlurb={false}
      isSkinny={false}
    />
  )

  expect(screen.queryByText('iteration')).not.toBeInTheDocument()
})

test('renders mentoring requested', async () => {
  const exercise: Exercise = {
    slug: 'lasagna',
    type: 'practice',
    title: "Lucian's Luscious Lasagna",
    iconUrl: 'https://exercism.test/exercise_icon',
    blurb: 'Tasty exercise',
    difficulty: 'easy',
    isUnlocked: true,
    isRecommended: true,
    isExternal: false,
    links: {
      self: 'https://exercism.test/exercise',
    },
  }
  const solution = buildSolution({
    status: 'completed',
    mentoringStatus: 'requested',
  })
  const track = buildTrack()

  render(
    <Info
      exercise={exercise}
      track={track}
      solution={solution}
      renderBlurb={false}
      isSkinny={false}
    />
  )

  expect(screen.getByAltText('Mentoring requested')).toBeInTheDocument()
})
test('renders mentoring in progress', async () => {
  const exercise: Exercise = {
    slug: 'lasagna',
    type: 'practice',
    title: "Lucian's Luscious Lasagna",
    iconUrl: 'https://exercism.test/exercise_icon',
    blurb: 'Tasty exercise',
    difficulty: 'easy',
    isUnlocked: true,
    isRecommended: true,
    isExternal: false,
    links: {
      self: 'https://exercism.test/exercise',
    },
  }
  const solution = buildSolution({
    status: 'completed',
    mentoringStatus: 'in_progress',
  })
  const track = buildTrack()

  render(
    <Info
      exercise={exercise}
      track={track}
      solution={solution}
      renderBlurb={false}
      isSkinny={false}
    />
  )

  expect(screen.getByAltText('Mentoring in progress')).toBeInTheDocument()
})
test('renders mentoring finished', async () => {
  const exercise: Exercise = {
    slug: 'lasagna',
    type: 'practice',
    title: "Lucian's Luscious Lasagna",
    iconUrl: 'https://exercism.test/exercise_icon',
    blurb: 'Tasty exercise',
    difficulty: 'easy',
    isUnlocked: true,
    isRecommended: true,
    isExternal: false,
    links: {
      self: 'https://exercism.test/exercise',
    },
  }
  const solution = buildSolution({
    status: 'completed',
    mentoringStatus: 'finished',
  })
  const track = buildTrack()

  render(
    <Info
      exercise={exercise}
      track={track}
      solution={solution}
      renderBlurb={false}
      isSkinny={false}
    />
  )

  expect(screen.getByAltText('Mentoring finished')).toBeInTheDocument()
})

test('does not render number of mentoring comments when solution has 0', async () => {
  const exercise: Exercise = {
    slug: 'lasagna',
    type: 'practice',
    title: "Lucian's Luscious Lasagna",
    iconUrl: 'https://exercism.test/exercise_icon',
    blurb: 'Tasty exercise',
    difficulty: 'easy',
    isUnlocked: true,
    isRecommended: true,
    isExternal: false,
    links: {
      self: 'https://exercism.test/exercise',
    },
  }
  const solution = buildSolution({
    status: 'completed',
    hasNotifications: true,
    numIterations: 0,
  })
  const track = buildTrack()

  render(
    <Info
      exercise={exercise}
      track={track}
      solution={solution}
      renderBlurb={false}
      isSkinny={false}
    />
  )

  expect(screen.queryByText('0')).not.toBeInTheDocument()
})

test('does not render number of mentoring comments when there is no solution', async () => {
  const exercise: Exercise = {
    slug: 'lasagna',
    type: 'practice',
    title: "Lucian's Luscious Lasagna",
    iconUrl: 'https://exercism.test/exercise_icon',
    blurb: 'Tasty exercise',
    difficulty: 'easy',
    isUnlocked: true,
    isRecommended: true,
    isExternal: false,
    links: {
      self: 'https://exercism.test/exercise',
    },
  }
  const track = buildTrack()

  render(
    <Info
      exercise={exercise}
      track={track}
      renderBlurb={false}
      isSkinny={false}
    />
  )

  expect(screen.queryByText('0')).not.toBeInTheDocument()
})
