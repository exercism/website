export type SortableTableClasses = Record<'sortButton', string>

// The up and down arrows are separate paths, so a sorted column can
// highlight the one that shows its direction.
const ARROWS =
  '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path data-arrow="up" d="m7 9 5-5 5 5"/><path data-arrow="down" d="m7 15 5 5 5-5"/></svg>'

const collator = new Intl.Collator(undefined, { numeric: true })

/**
 * Turns each heading in a table's header row into a button that sorts the
 * table by its column, as tables on Discourse did. It works on the HTML, so
 * the server renders the buttons too. A heading with a link in it stays as it
 * is, because a link can't go inside a button.
 */
export function addTableSorting(
  html: string,
  classes: SortableTableClasses
): string {
  return html.replace(/<thead>[\s\S]*?<\/thead>/g, (head) =>
    head.replace(
      /<th(\s[^>]*)?>([\s\S]*?)<\/th>/g,
      (cell, attributes = '', content: string) =>
        /<(a|button)[\s>]/.test(content)
          ? cell
          : `<th${attributes}><button type="button" class="${classes.sortButton}" data-sort-column>${content}${ARROWS}</button></th>`
    )
  )
}

// Sorts the table for a click on one of its headings. The first click sorts
// the column A to Z, and the next Z to A. Rows that tie keep their order, so
// sorting by one column and then another sorts by both, with the last one
// first.
export function handleTableSortClick(target: EventTarget): void {
  const button =
    target instanceof Element
      ? target.closest('button[data-sort-column]')
      : null
  const heading = button?.closest('th')
  const table = heading?.closest('table')
  const body = table?.tBodies[0]
  if (!heading || !table || !body) {
    return
  }

  const ascending = heading.getAttribute('aria-sort') !== 'ascending'
  table.querySelectorAll('thead th[aria-sort]').forEach((other) => {
    other.removeAttribute('aria-sort')
  })
  heading.setAttribute('aria-sort', ascending ? 'ascending' : 'descending')

  const rows = sortRows(Array.from(body.rows), heading.cellIndex, ascending)
  body.append(...rows)
}

function sortRows(
  rows: HTMLTableRowElement[],
  column: number,
  ascending: boolean
): HTMLTableRowElement[] {
  const text = (row: HTMLTableRowElement) =>
    row.cells[column]?.textContent?.trim() ?? ''
  const direction = ascending ? 1 : -1
  return rows.sort((a, b) => direction * collator.compare(text(a), text(b)))
}
