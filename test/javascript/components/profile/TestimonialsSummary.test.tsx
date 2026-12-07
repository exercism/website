import React from 'react'
import { render } from '@testing-library/react'
import TestimonialsSummary from '@/components/profile/TestimonialsSummary'

describe('TestimonialsSummary', () => {
  test('renders nothing when there are no testimonials', () => {
    const { container } = render(
      <TestimonialsSummary
        handle="mentor"
        flair="insider"
        numTestimonials={1}
        numSolutionsMentored={1}
        numStudentsHelped={1}
        numTestimonialsReceived={1}
        testimonials={[]}
        links={{ all: '' }}
      />
    )

    expect(container).toBeEmptyDOMElement()
  })
})
