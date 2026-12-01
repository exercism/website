import React from 'react'
import { render } from '@testing-library/react'
import { ForumHead } from '@/components/forum/layout/ForumHead'

const mockHead = jest.fn(
  (_props: { title?: string; children?: unknown }) => null
)

jest.mock('@inertiajs/react', () => ({
  Head: (props: { title?: string; children?: unknown }) => mockHead(props),
}))

describe('ForumHead', () => {
  it("sets the title through Head's title prop", () => {
    render(<ForumHead title="Arrays & <T> in Rust" canonicalPath="/forum" />)

    const { title, children } = mockHead.mock.calls[0][0]
    const tags = React.Children.toArray(children as React.ReactNode).map(
      (child) => (child as React.ReactElement).type
    )
    expect(title).toBe('Arrays & <T> in Rust | Exercism')
    expect(tags).toEqual(['link'])
  })
})
