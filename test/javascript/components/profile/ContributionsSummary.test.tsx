import React from 'react'
import { render, act } from '@testing-library/react'
import ContributionsSummary from '@/components/profile/ContributionsSummary'
import { TrackContribution } from '@/components/types'
import { useChart } from '@/components/profile/contributions-summary/use-chart'

jest.mock('@/components/profile/contributions-summary/use-chart', () => ({
  useChart: jest.fn(),
}))

const track = (slug: string | null): TrackContribution =>
  ({
    slug,
    title: 'All',
    iconUrl: '',
    totalReputation: 0,
    categories: [
      'publishing',
      'mentoring',
      'authoring',
      'building',
      'maintaining',
      'other',
    ].map((id) => ({ id, reputation: 0, metricCount: 0 })),
  } as unknown as TrackContribution)

describe('ContributionsSummary', () => {
  afterEach(() => {
    jest.useRealTimers()
  })

  test('leaves the labels alone when the chart has no radial scale', () => {
    jest.useFakeTimers()

    // A chart that was destroyed, or never drew, has no scales.
    const chart = {
      scales: {},
      getDatasetMeta: () => ({}),
    }
    ;(useChart as jest.Mock).mockReturnValue({ chart })

    render(
      <ContributionsSummary
        tracks={[track(null)]}
        links={{ contributions: '/contributions' }}
      />
    )

    expect(() => act(() => jest.advanceTimersByTime(300))).not.toThrow()
  })
})
