import React from 'react'
import { render } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import ImpactMap from '@/components/impact/map'
import { Metric } from '@/components/types'

test('renders an open issue metric that has no user', () => {
  const metric = {
    id: 1,
    type: 'open_issue_metric',
    coordinates: [35.6897, 139.6895],
    countryCode: 'jp',
    countryName: 'Japan',
  } as unknown as Metric

  const { container } = render(<ImpactMap initialMetrics={[metric]} />)

  // eslint-disable-next-line testing-library/no-container, testing-library/no-node-access -- the point is an empty, positioned div with no role, label or text to query by
  const point = container.querySelector('.metric-open_issue_metric')
  expect(point).toBeInTheDocument()
  expect(point).toBeEmptyDOMElement()
})
