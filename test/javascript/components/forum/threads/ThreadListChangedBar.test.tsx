import React from 'react'
import { fireEvent, render, screen } from '@testing-library/react'
import { ThreadListChangedBar } from '@/components/forum/threads/ThreadListChangedBar'

describe('ThreadListChangedBar', () => {
  it('says how many threads are new or updated, and shows them on a click', () => {
    const onShow = jest.fn()
    render(<ThreadListChangedBar count={2} onShow={onShow} />)

    expect(screen.getByText('2 new or updated threads')).toBeInTheDocument()
    fireEvent.click(screen.getByText('Show'))
    expect(onShow).toHaveBeenCalledTimes(1)
  })

  it('says the list has changed when no thread is new or updated', () => {
    render(<ThreadListChangedBar count={0} onShow={jest.fn()} />)

    expect(screen.getByText('The list has changed')).toBeInTheDocument()
  })
})
