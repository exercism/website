import { initUserMenuLanguageSwitcher } from '@/utils/user-menu-language-switcher'

// The listeners live on document, so register them once for the whole file.
initUserMenuLanguageSwitcher()

function render(): {
  details: HTMLDetailsElement
  summary: HTMLElement
  option: HTMLElement
  link: HTMLAnchorElement
} {
  document.body.innerHTML = `
    <ul>
      <li><a href="#dashboard" id="link">Dashboard</a></li>
      <li class="language">
        <details class="language-switcher" open>
          <summary>magyar</summary>
          <div class="language-panel"><button id="option">English</button></div>
        </details>
      </li>
    </ul>`

  return {
    details: document.querySelector('details')!,
    summary: document.querySelector('summary')!,
    option: document.getElementById('option')!,
    link: document.getElementById('link') as HTMLAnchorElement,
  }
}

function tap(target: Element): MouseEvent {
  target.dispatchEvent(
    new MouseEvent('mousedown', { bubbles: true, cancelable: true })
  )
  const click = new MouseEvent('click', { bubbles: true, cancelable: true })
  target.dispatchEvent(click)

  return click
}

test('a tap outside the list closes it without following the link', () => {
  const { details, link } = render()
  const mousedownBelow = jest.fn()
  document.body.addEventListener('mousedown', mousedownBelow)

  const click = tap(link)

  expect(details.open).toBe(false)
  expect(click.defaultPrevented).toBe(true)
  expect(mousedownBelow).not.toHaveBeenCalled()

  document.body.removeEventListener('mousedown', mousedownBelow)
})

test('a tap inside the list leaves it open', () => {
  const { details, option } = render()

  const click = tap(option)

  expect(details.open).toBe(true)
  expect(click.defaultPrevented).toBe(false)
})

test('a tap outside with the list closed goes through', () => {
  const { details, link } = render()
  details.open = false

  const click = tap(link)

  expect(click.defaultPrevented).toBe(false)
})

test('a mousedown without a click does not swallow a later click', () => {
  const { link } = render()

  link.dispatchEvent(new MouseEvent('mousedown', { bubbles: true }))
  link.dispatchEvent(new MouseEvent('mousedown', { bubbles: true }))
  const click = new MouseEvent('click', { bubbles: true, cancelable: true })
  link.dispatchEvent(click)

  expect(click.defaultPrevented).toBe(false)
})

test('Escape closes the list, returns focus to it and stops there', () => {
  const { details, summary, option } = render()
  const keydownBelow = jest.fn()
  document.body.addEventListener('keydown', keydownBelow)

  option.dispatchEvent(
    new KeyboardEvent('keydown', { key: 'Escape', bubbles: true })
  )

  expect(details.open).toBe(false)
  expect(document.activeElement).toBe(summary)
  expect(keydownBelow).not.toHaveBeenCalled()

  document.body.removeEventListener('keydown', keydownBelow)
})

test("a tap on the phone menu's close button goes through", () => {
  const { details } = render()
  const close = document.createElement('button')
  close.className = 'dropdown-close'
  document.body.prepend(close)
  const mousedownBelow = jest.fn()
  document.body.addEventListener('mousedown', mousedownBelow)

  const click = tap(close)

  expect(details.open).toBe(false)
  expect(click.defaultPrevented).toBe(false)
  expect(mousedownBelow).toHaveBeenCalled()

  document.body.removeEventListener('mousedown', mousedownBelow)
})
