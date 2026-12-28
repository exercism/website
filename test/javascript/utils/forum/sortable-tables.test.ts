/* eslint-disable testing-library/no-node-access -- These helpers work on plain HTML. */
import {
  addTableSorting,
  handleTableSortClick,
} from '@/utils/forum/sortable-tables'

const classes = { sortButton: 'sort' }

const TABLE =
  '<table><thead><tr><th>Drafted?</th><th>Exercise</th><th>Claimed</th></tr></thead><tbody>' +
  '<tr><td>[]</td><td>bank-account</td><td>@BNAndras</td></tr>' +
  '<tr><td>[x]</td><td>knapsack</td><td>@BNAndras</td></tr>' +
  '<tr><td>[]</td><td>change</td><td></td></tr>' +
  '<tr><td>[x]</td><td>acronym</td><td>@BNAndras</td></tr>' +
  '</tbody></table>'

function build(html: string): HTMLElement {
  document.body.innerHTML = addTableSorting(html, classes)
  return document.body
}

function clickHeading(body: HTMLElement, name: string) {
  const button = Array.from(body.querySelectorAll('th button')).find(
    (b) => b.textContent === name
  ) as Element
  handleTableSortClick(button)
}

function column(body: HTMLElement, index: number): string[] {
  return Array.from(body.querySelectorAll('tbody tr')).map(
    (row) => (row as HTMLTableRowElement).cells[index].textContent ?? ''
  )
}

describe('addTableSorting', () => {
  it('puts a sort button in each heading of the header row', () => {
    const body = build(TABLE)

    expect(
      Array.from(body.querySelectorAll('th > button.sort')).map(
        (b) => b.textContent
      )
    ).toEqual(['Drafted?', 'Exercise', 'Claimed'])
  })

  it('keeps the heading cell attributes', () => {
    const body = build(
      '<table><thead><tr><th align="right">n</th></tr></thead></table>'
    )

    expect(body.querySelector('th')?.getAttribute('align')).toBe('right')
  })

  it('leaves a heading with a link in it alone', () => {
    const body = build(
      '<table><thead><tr><th><a href="/x">x</a></th></tr></thead></table>'
    )

    expect(body.querySelector('th button')).toBeNull()
  })

  it('leaves headings outside a header row alone', () => {
    const body = build('<table><tbody><tr><th>x</th></tr></tbody></table>')

    expect(body.querySelector('th button')).toBeNull()
  })
})

describe('handleTableSortClick', () => {
  it('sorts by the column, then reverses on a second click', () => {
    const body = build(TABLE)

    clickHeading(body, 'Exercise')
    expect(column(body, 1)).toEqual([
      'acronym',
      'bank-account',
      'change',
      'knapsack',
    ])
    expect(body.querySelectorAll('th')[1].getAttribute('aria-sort')).toBe(
      'ascending'
    )

    clickHeading(body, 'Exercise')
    expect(column(body, 1)).toEqual([
      'knapsack',
      'change',
      'bank-account',
      'acronym',
    ])
    expect(body.querySelectorAll('th')[1].getAttribute('aria-sort')).toBe(
      'descending'
    )
  })

  it('puts unticked boxes before ticked ones', () => {
    const body = build(TABLE)

    clickHeading(body, 'Drafted?')

    expect(column(body, 0)).toEqual(['[]', '[]', '[x]', '[x]'])
  })

  it('keeps the previous order for rows that tie', () => {
    const body = build(TABLE)

    clickHeading(body, 'Exercise')
    clickHeading(body, 'Drafted?')

    expect(column(body, 1)).toEqual([
      'bank-account',
      'change',
      'acronym',
      'knapsack',
    ])
    expect(body.querySelectorAll('th[aria-sort]')).toHaveLength(1)
  })

  it('sorts numbers by their value', () => {
    const body = build(
      '<table><thead><tr><th>n</th></tr></thead><tbody>' +
        '<tr><td>10</td></tr><tr><td>9</td></tr><tr><td>100</td></tr>' +
        '</tbody></table>'
    )

    clickHeading(body, 'n')

    expect(column(body, 0)).toEqual(['9', '10', '100'])
  })
})
