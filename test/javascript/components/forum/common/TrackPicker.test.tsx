import React from 'react'
import { fireEvent, render, screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { TrackPicker } from '@/components/forum/common/TrackPicker'
import { ForumSelect } from '@/components/forum/common/ForumSelect'

const tracks = ['C', 'JavaScript', 'Racket', 'TypeScript'].map((title) => ({
  slug: title.toLowerCase(),
  title,
  iconUrl: `https://example.test/${title}.svg`,
}))

const onChange = jest.fn()

function renderPicker() {
  render(
    <TrackPicker
      ariaLabel="Track"
      anyLabel="Any track"
      tracks={tracks}
      value={null}
      onChange={onChange}
    />
  )
}

const picker = () => screen.getByRole('button')
const box = () => screen.getByRole('textbox', { name: 'Filter tracks' })
const press = (element: HTMLElement, key: string) =>
  fireEvent.keyDown(element, { key })
const item = (index: number) => screen.getAllByRole('menuitem')[index]
const options = () =>
  screen.queryAllByRole('menuitem').map((item) => item.textContent)

describe('TrackPicker', () => {
  beforeEach(() => jest.clearAllMocks())

  it('filters the tracks as you type', async () => {
    renderPicker()
    await userEvent.click(picker())

    expect(box()).toHaveFocus()
    expect(options()).toEqual([
      'Any track',
      'C',
      'JavaScript',
      'Racket',
      'TypeScript',
    ])

    await userEvent.type(box(), ' SCRIPT')
    expect(options()).toEqual(['JavaScript', 'TypeScript'])

    await userEvent.click(screen.getByRole('radio', { name: /TypeScript/ }))
    expect(onChange).toHaveBeenCalledWith('typescript')
  })

  it('leaves out "Any track" while there is text in the box', async () => {
    renderPicker()
    await userEvent.click(picker())
    await userEvent.type(box(), 'rac')

    expect(options()).toEqual(['Racket'])
  })

  it('says when no track matches', async () => {
    renderPicker()
    await userEvent.click(picker())
    expect(screen.getByRole('status')).toBeEmptyDOMElement()

    await userEvent.type(box(), 'zzz')
    expect(options()).toEqual([])
    expect(screen.getByRole('status')).toHaveTextContent('No tracks found')

    press(box(), 'ArrowDown')
    expect(box()).toHaveFocus()
  })

  it('works by keyboard', async () => {
    renderPicker()
    press(picker(), 'ArrowDown')
    expect(box()).toHaveFocus()

    await userEvent.type(box(), 'script')
    press(box(), 'ArrowDown')
    expect(item(0)).toHaveFocus()
    press(item(0), 'ArrowUp')
    expect(box()).toHaveFocus()
    press(box(), 'ArrowDown')
    press(item(0), 'ArrowDown')
    press(item(1), 'Enter')

    expect(onChange).toHaveBeenCalledTimes(1)
    expect(onChange).toHaveBeenCalledWith('typescript')
  })

  it('closes on Escape without closing what is around it, and starts empty next time', async () => {
    const onKeyDown = jest.fn()
    render(
      <div onKeyDown={(e) => e.key === 'Escape' && onKeyDown()}>
        <TrackPicker
          ariaLabel="Track"
          tracks={tracks}
          value="c"
          onChange={onChange}
        />
      </div>
    )
    await userEvent.click(picker())
    await userEvent.type(box(), 'script')
    press(box(), 'Escape')

    expect(screen.queryByRole('textbox')).toBeNull()
    expect(picker()).toHaveFocus()
    expect(onKeyDown).not.toHaveBeenCalled()

    await userEvent.click(picker())
    expect(box()).toHaveValue('')
    expect(options()).toHaveLength(4)
  })

  it('does not submit a form around it on Enter', async () => {
    const onSubmit = jest.fn((e: React.FormEvent) => e.preventDefault())
    render(
      <form onSubmit={onSubmit}>
        <TrackPicker
          ariaLabel="Track"
          tracks={tracks}
          value="c"
          onChange={onChange}
        />
        <button type="submit">Search</button>
      </form>
    )
    await userEvent.click(screen.getAllByRole('button')[0])
    await userEvent.type(box(), 'script{enter}')

    expect(onSubmit).not.toHaveBeenCalled()
  })

  it('leaves the focus alone when opened by touch', () => {
    renderPicker()
    const click = new MouseEvent('click', { bubbles: true })
    Object.defineProperty(click, 'pointerType', { value: 'touch' })
    fireEvent(picker(), click)

    expect(box()).not.toHaveFocus()
  })
})

it('other dropdowns have no filter box, and open on their first option', () => {
  render(
    <ForumSelect
      ariaLabel="Order"
      choices={[
        { value: 'latest', label: 'Latest' },
        { value: 'oldest', label: 'Oldest' },
      ]}
      value="latest"
      onChange={onChange}
    />
  )
  press(picker(), 'ArrowDown')

  expect(screen.queryByRole('textbox')).toBeNull()
  expect(item(0)).toHaveFocus()
  press(item(0), 'ArrowUp')
  expect(item(1)).toHaveFocus()
})
