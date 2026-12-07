import { createChartConfig } from '@/components/impact/chart-elements/chart-config'
import { CANVAS_CUSTOM_POINTS } from '@/components/impact/chart-elements'

describe('the impact chart config', () => {
  // Registered globally with Chart.register, the milestone plugin would also
  // run on charts without milestones, such as the contributions chart on
  // profiles, and crash them.
  test('passes the milestone plugin to the impact chart only', () => {
    const config = createChartConfig([1, 2], ['a', 'b'], [], {})

    expect(config.plugins).toContain(CANVAS_CUSTOM_POINTS)
  })
})
