/* eslint-disable testing-library/no-container, testing-library/no-node-access -- The diff marks words with del and ins elements, which have no accessible query. */
import React from 'react'
import { render, screen } from '@testing-library/react'
import { RevisionDiff } from '@/components/forum/post/RevisionDiff'

function renderDiff(before: string, after: string) {
  return render(
    <RevisionDiff
      before={before}
      after={after}
      beforeLabel="Version 1"
      afterLabel="Version 2"
    />
  )
}

describe('RevisionDiff', () => {
  it('shows the older version on the left and the newer one on the right', () => {
    renderDiff('Hello', 'Hello')

    const sides = screen.getAllByRole('region')
    expect(sides.map((side) => side.getAttribute('aria-label'))).toEqual([
      'Version 1',
      'Version 2',
    ])
  })

  it('gives an unchanged line no class for a change', () => {
    renderDiff('Intro\nOld', 'Intro\nNew')

    for (const line of screen.getAllByText('Intro')) {
      expect(line.className).toBe('line')
    }
  })

  it('marks the removed words on the old side and the added words on the new side', () => {
    renderDiff('Intro\nThe quick fox jumps', 'Intro\nThe slow fox jumps')

    const [oldSide, newSide] = screen.getAllByRole('region')
    expect(
      Array.from(oldSide.querySelectorAll('del')).map((el) => el.textContent)
    ).toEqual(['quick'])
    expect(oldSide.querySelectorAll('ins')).toHaveLength(0)
    expect(
      Array.from(newSide.querySelectorAll('ins')).map((el) => el.textContent)
    ).toEqual(['slow'])
    expect(newSide.querySelectorAll('del')).toHaveLength(0)
  })

  it('marks a whole line that was added, and leaves the old side a gap', () => {
    renderDiff('First', 'First\nSecond')

    const [oldSide, newSide] = screen.getAllByRole('region')
    expect(newSide.querySelector('ins')?.textContent).toBe('Second')
    expect(oldSide.querySelector('[aria-hidden="true"]')).toBeInTheDocument()
  })

  it('keeps unchanged lines unmarked', () => {
    const { container } = renderDiff('Same\nOld', 'Same\nNew')

    expect(screen.getAllByText('Same')).toHaveLength(2)
    expect(container.querySelectorAll('del, ins')).toHaveLength(2)
  })
})
