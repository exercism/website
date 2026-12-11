/* eslint-disable testing-library/no-node-access -- Testing Library can't query document.head. */
import React from 'react'
import { render } from '@testing-library/react'
import { PageHead, type PageMeta } from '@/inertia/PageHead'

// Inertia's Head needs a running Inertia app, so this renders its title and
// children in place to check the tags PageHead hands it. React puts them in
// document.head. Head itself escapes the title.
jest.mock('@inertiajs/react', () => ({
  Head: ({
    title,
    children,
  }: {
    title?: string
    children: React.ReactNode
  }) => (
    <>
      {title ? <title>{title}</title> : null}
      {children}
    </>
  ),
}))

const meta: PageMeta = {
  title: 'Tom & Jerry',
  documentTitle: '(3) Tom & Jerry',
  description: 'A description',
  url: 'https://exercism.org/about',
  imageUrl: 'https://exercism-v3-icons.s3.eu-west-2.amazonaws.com/meta/og.png',
  canonicalUrl: 'https://exercism.org/about',
  alternates: [
    { hreflang: 'x-default', href: 'https://exercism.org/about' },
    { hreflang: 'de', href: 'https://exercism.org/de/about' },
  ],
}

function tags(head: HTMLElement) {
  return Array.from(head.children).map((element) => ({
    tag: element.tagName.toLowerCase(),
    key: element.getAttribute('head-key'),
    name: element.getAttribute('name') || element.getAttribute('property'),
    value:
      element.getAttribute('content') ||
      element.getAttribute('href') ||
      element.textContent,
  }))
}

test('sets every page-specific tag, each with its own head-key', () => {
  render(<PageHead meta={meta} />)

  expect(tags(document.head)).toEqual([
    { tag: 'title', key: null, name: null, value: '(3) Tom & Jerry' },
    {
      tag: 'meta',
      key: 'description',
      name: 'description',
      value: 'A description',
    },
    { tag: 'link', key: 'canonical', name: null, value: meta.canonicalUrl },
    {
      tag: 'link',
      key: 'alternate-x-default',
      name: null,
      value: 'https://exercism.org/about',
    },
    {
      tag: 'link',
      key: 'alternate-de',
      name: null,
      value: 'https://exercism.org/de/about',
    },
    { tag: 'meta', key: 'twitter:url', name: 'twitter:url', value: meta.url },
    {
      tag: 'meta',
      key: 'twitter:title',
      name: 'twitter:title',
      value: 'Tom & Jerry',
    },
    {
      tag: 'meta',
      key: 'twitter:description',
      name: 'twitter:description',
      value: 'A description',
    },
    {
      tag: 'meta',
      key: 'twitter:image',
      name: 'twitter:image',
      value: meta.imageUrl,
    },
    { tag: 'meta', key: 'og:title', name: 'og:title', value: 'Tom & Jerry' },
    { tag: 'meta', key: 'og:url', name: 'og:url', value: meta.url },
    { tag: 'meta', key: 'og:image', name: 'og:image', value: meta.imageUrl },
    {
      tag: 'meta',
      key: 'og:description',
      name: 'og:description',
      value: 'A description',
    },
  ])
})

test('leaves out the canonical link when the page has none', () => {
  render(<PageHead meta={{ ...meta, canonicalUrl: null, alternates: [] }} />)

  expect(document.head.querySelector('meta[name=description]')).not.toBeNull()
  expect(document.head.querySelector('link[rel=canonical]')).toBeNull()
  expect(document.head.querySelector('link[rel=alternate]')).toBeNull()
})

test('writes hreflang in lower case, as the HAML layout does', () => {
  render(<PageHead meta={meta} />)

  const alternates = document.head.querySelectorAll('link[rel="alternate"]')
  expect(
    Array.from(alternates).map((link) => link.getAttribute('hreflang'))
  ).toEqual(['x-default', 'de'])
})

test('writes structured data as JSON-LD when the page has some', () => {
  const json = '{"@type":"BreadcrumbList"}'
  render(<PageHead meta={{ ...meta, structuredData: json }} />)

  // React keeps a script where it is rendered, so this looks in the whole
  // document. Inertia's Head moves it into the head.
  const script = document.querySelector('script[type="application/ld+json"]')
  expect(script?.getAttribute('head-key')).toBe('structured-data')
  expect(script?.innerHTML).toBe(json)
})

test('leaves out structured data when the page has none', () => {
  render(<PageHead meta={meta} />)

  expect(
    document.querySelector('script[type="application/ld+json"]')
  ).toBeNull()
})
