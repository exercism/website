import React from 'react'
import { act, fireEvent, render, screen } from '@testing-library/react'
import { SingleSelect } from '@/components/common/SingleSelect'

const ROW = 40
const LIST = 200
const options = Array.from({ length: 20 }, (_, i) => `Option ${i + 1}`)
const filter = {
  label: 'Filter options',
  noMatchesLabel: 'No options found',
  textOf: (option: string) => option,
}

const Option = ({ option }: { option: string }) => <>{option}</>
const button = () => screen.getByRole('button')
const list = () => screen.getByRole('menu')
// eslint-disable-next-line testing-library/no-node-access -- the panel has no role, and is what scrolls
const panel = () => list().parentElement as HTMLElement
const item = (index: number) => screen.getAllByRole('menuitem')[index]
const nextFrame = () =>
  act(() => new Promise<void>((done) => requestAnimationFrame(() => done())))

function renderSelect(props = {}) {
  render(
    <SingleSelect<string>
      options={options}
      value="Option 15"
      setValue={jest.fn()}
      SelectedComponent={Option}
      OptionComponent={Option}
      {...props}
    />
  )
}

// jsdom has no layout, so this gives each row a height and a place in the list,
// and the list a height of five rows.
function layOut(scroller: () => HTMLElement) {
  jest
    .spyOn(Element.prototype, 'clientHeight', 'get')
    .mockImplementation(() => LIST)
  jest
    .spyOn(Element.prototype, 'getBoundingClientRect')
    .mockImplementation(function (this: Element) {
      const index = screen
        .queryAllByRole('menuitem')
        .indexOf(this as HTMLElement)
      const top = index < 0 ? 0 : index * ROW - scroller().scrollTop
      const height = index < 0 ? LIST : ROW
      return { top, bottom: top + height, height } as DOMRect
    })
}

describe('SingleSelect', () => {
  const scrollIntoView = jest.fn()

  beforeEach(() => {
    scrollIntoView.mockClear()
    Element.prototype.scrollIntoView = scrollIntoView
  })
  afterEach(() => {
    jest.restoreAllMocks()
    delete (Element.prototype as Partial<Element>).scrollIntoView
  })

  it.each([
    ['the panel', {}, panel],
    ['the list under a filter box', { filter }, list],
  ])(
    'opens with %s scrolled to the chosen option, and leaves the page alone',
    async (_, props, scroller) => {
      layOut(scroller)
      renderSelect(props)
      fireEvent.click(button())
      await nextFrame()

      expect(scroller().scrollTop).toBe(15 * ROW - LIST)
      expect(scrollIntoView).not.toHaveBeenCalled()
      expect(document.documentElement.scrollTop).toBe(0)
    }
  )

  it.each([
    ['ArrowDown', 0],
    ['ArrowUp', options.length - 1],
  ])(
    'keeps the option focused by %s in view when it opens the list',
    async (key, index) => {
      layOut(panel)
      renderSelect()
      fireEvent.keyDown(button(), { key })
      await nextFrame()

      expect(item(index)).toHaveFocus()
      expect(panel().scrollTop).toBe(0)
      expect(scrollIntoView).not.toHaveBeenCalled()
    }
  )
})
