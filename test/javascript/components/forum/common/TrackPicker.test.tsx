import React from 'react'
import { fireEvent, render, screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { TrackPicker } from '@/components/forum/common/TrackPicker'
import { ForumSelect } from '@/components/forum/common/ForumSelect'

const tracksCalled = (...titles: string[]) =>
  titles.map((title) => ({
    slug: title.toLowerCase(),
    title,
    iconUrl: `https://example.test/${title}.svg`,
  }))
const tracks = tracksCalled('C', 'JavaScript', 'Racket', 'TypeScript')

const onChange = jest.fn()

function renderPicker(titles?: string[]) {
  render(
    <TrackPicker
      ariaLabel="Track"
      anyLabel="Any track"
      tracks={titles ? tracksCalled(...titles) : tracks}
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

  it('puts titles that start with the text first, each group in its own order', async () => {
    renderPicker(['Arturo', 'Clojure', 'R', 'Racket', 'Ruby'])
    await userEvent.click(picker())
    await userEvent.type(box(), 'r')

    expect(options()).toEqual(['R', 'Racket', 'Ruby', 'Arturo', 'Clojure'])
  })

  it('picks the first match on Enter', async () => {
    renderPicker(['Arturo', 'R', 'Racket'])
    await userEvent.click(picker())
    await userEvent.type(box(), 'r{enter}')

    expect(onChange).toHaveBeenCalledTimes(1)
    expect(onChange).toHaveBeenCalledWith('r')
    expect(screen.queryByRole('textbox')).toBeNull()
  })

  it.each([
    ['nothing typed', '{enter}'],
    ['only spaces typed', '  {enter}'],
    ['no matches', 'zzz{enter}'],
  ])('does nothing on Enter with %s', async (_, text) => {
    renderPicker()
    await userEvent.click(picker())
    await userEvent.type(box(), text)

    expect(onChange).not.toHaveBeenCalled()
    expect(box()).toBeInTheDocument()
  })

  it.each(['script{enter}', 'zzz{enter}', '{enter}'])(
    'does not submit a form around it when you type "%s"',
    async (text) => {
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
      await userEvent.type(box(), text)

      expect(onSubmit).not.toHaveBeenCalled()
    }
  )

  it.each(['mouse', 'touch'])(
    'puts the cursor in the box each time it is opened by %s',
    (pointerType) => {
      renderPicker()
      const clickPicker = () => {
        const click = new MouseEvent('click', { bubbles: true })
        Object.defineProperty(click, 'pointerType', { value: pointerType })
        fireEvent(picker(), click)
      }

      clickPicker()
      expect(box()).toHaveFocus()

      clickPicker()
      expect(screen.queryByRole('textbox')).toBeNull()

      clickPicker()
      expect(box()).toHaveFocus()
    }
  )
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
