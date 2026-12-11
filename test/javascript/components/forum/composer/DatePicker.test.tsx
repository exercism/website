import React from 'react'
import { fireEvent, render, screen } from '@testing-library/react'
import { DatePicker } from '@/components/forum/composer/DatePicker'

describe('DatePicker', () => {
  beforeEach(() => {
    jest.useFakeTimers().setSystemTime(new Date('2026-12-02T10:00:00Z'))
    // The author's browser is in Tokyo, whatever zone the tests run in.
    const resolvedOptions = Intl.DateTimeFormat.prototype.resolvedOptions
    jest
      .spyOn(Intl.DateTimeFormat.prototype, 'resolvedOptions')
      .mockImplementation(function (this: Intl.DateTimeFormat) {
        return { ...resolvedOptions.call(this), timeZone: 'Asia/Tokyo' }
      })
  })

  afterEach(() => {
    jest.useRealTimers()
    jest.restoreAllMocks()
  })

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

  it('tells the author which time zone they are writing in', () => {
    render(<DatePicker onInsert={jest.fn()} onClose={jest.fn()} />)

    expect(
      screen.getByText(/In your time zone \(Asia\/Tokyo\)/)
    ).toBeInTheDocument()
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

  it("leaves the composer's form alone when it inserts", () => {
    const onSubmit = jest.fn((event: React.FormEvent) => event.preventDefault())
    const onInsert = jest.fn()
    render(
      <form onSubmit={onSubmit}>
        <DatePicker onInsert={onInsert} onClose={jest.fn()} />
      </form>
    )

    fireEvent.click(screen.getByRole('button', { name: 'Insert' }))
    fireEvent.keyDown(screen.getByLabelText('Date'), { key: 'Enter' })

    expect(onInsert).toHaveBeenCalledTimes(2)
    expect(onSubmit).not.toHaveBeenCalled()
  })

  it('closes on Escape', () => {
    const onClose = jest.fn()
    render(<DatePicker onInsert={jest.fn()} onClose={onClose} />)

    fireEvent.keyDown(screen.getByLabelText('Date'), { key: 'Escape' })
    expect(onClose).toHaveBeenCalled()
  })
})
