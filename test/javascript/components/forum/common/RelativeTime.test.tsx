import React, { act } from 'react'
import { renderToString } from 'react-dom/server'
import { hydrateRoot } from 'react-dom/client'
import { RelativeTime } from '@/components/forum/common/RelativeTime'

const posted = '2026-12-08T09:00:00Z'

async function hydrateAt(now: string, element: React.ReactElement) {
  const container = document.createElement('div')
  container.innerHTML = renderToString(element)
  document.body.appendChild(container)
  const serverText = container.textContent
  jest.setSystemTime(new Date(now))
  await act(async () => {
    hydrateRoot(container, element)
  })
  return { serverText, container }
}

describe('RelativeTime', () => {
  beforeEach(() => {
    jest.useFakeTimers()
    jest.setSystemTime(new Date('2026-12-08T09:05:00Z'))
  })
  afterEach(() => {
    jest.useRealTimers()
    document.body.innerHTML = ''
    document.head.innerHTML = ''
  })

  it("replaces a cached page's time with the browser's once hydrated", async () => {
    const { serverText, container } = await hydrateAt(
      '2026-12-08T12:00:00Z',
      <RelativeTime iso={posted} />
    )

    expect(serverText).toBe('5m ago')
    expect(container.textContent).toBe('3h ago')
  })

  it('uses the full wording when long', async () => {
    const { container } = await hydrateAt(
      '2026-12-08T12:00:00Z',
      <RelativeTime iso={posted} long />
    )

    expect(container.textContent).toBe('3 hours ago')
  })

  it('drops " ago" when compact', async () => {
    const { container } = await hydrateAt(
      '2026-12-08T12:00:00Z',
      <RelativeTime iso={posted} compact />
    )

    expect(container.textContent).toBe('3h')
  })

  it("uses the locale's wording without a suffix when compact", async () => {
    document.head.innerHTML = '<meta name="exercism-locale" content="de">'
    const { container } = await hydrateAt(
      '2026-12-08T12:00:00Z',
      <RelativeTime iso={posted} compact />
    )

    expect(container.textContent).toBe('3 Stunden')
  })
})
