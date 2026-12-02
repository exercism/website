import React from 'react'
import { fireEvent, render, screen } from '@testing-library/react'
import { DatePicker } from '@/components/forum/composer/DatePicker'

process.env.TZ = 'Asia/Tokyo'

describe('DatePicker', () => {
  beforeEach(() => {
    jest.useFakeTimers().setSystemTime(new Date('2026-12-02T10:00:00Z'))
  })

  afterEach(() => jest.useRealTimers())

  it("starts on now, in the author's time zone", () => {
    const onInsert = jest.fn()
    render(<DatePicker onInsert={onInsert} onClose={jest.fn()} />)

    expect(screen.getByLabelText('Date')).toHaveValue('2026-12-02')
    expect(screen.getByLabelText('Time (optional)')).toHaveValue('19:00')

    fireEvent.click(screen.getByRole('button', { name: 'Insert' }))
    expect(onInsert).toHaveBeenCalledWith(
      '<time datetime="2026-12-02T10:00:00Z">2 Dec 2026, 10:00 UTC</time>'
    )
  })

  it('inserts the date alone when the time is cleared', () => {
    const onInsert = jest.fn()
    render(<DatePicker onInsert={onInsert} onClose={jest.fn()} />)

    fireEvent.change(screen.getByLabelText('Time (optional)'), {
      target: { value: '' },
    })
    fireEvent.click(screen.getByRole('button', { name: 'Insert' }))
    expect(onInsert).toHaveBeenCalledWith(
      '<time datetime="2026-12-02">2 Dec 2026</time>'
    )
  })

  it('closes on Escape', () => {
    const onClose = jest.fn()
    render(<DatePicker onInsert={jest.fn()} onClose={onClose} />)

    fireEvent.keyDown(screen.getByLabelText('Date'), { key: 'Escape' })
    expect(onClose).toHaveBeenCalled()
  })
})
