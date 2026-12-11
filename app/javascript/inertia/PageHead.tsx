/* eslint-disable react/no-unknown-property -- head-key is Inertia's own prop for Head's children. */
import React from 'react'
import { Head } from '@inertiajs/react'

// Built by Inertia::Page#meta, with the same Rails helpers that fill
// layouts/_page_meta_tags.html.haml on HAML pages.
export type PageMeta = {
  title: string
  // The title with the unread notification count in front, for the tab
  documentTitle: string
  description: string
  url: string
  imageUrl: string
  canonicalUrl: string | null
  alternates: { hreflang: string; href: string }[]
  // JSON-LD for search engines, such as a thread's BreadcrumbList. The server
  // escapes it for a script tag.
  structuredData?: string | null
}

// Sets the head tags that change from page to page. Every Inertia page renders
// it with the meta prop from its controller. Each tag has a head-key, so on a
// visit to another page Inertia replaces the tag instead of adding a second one.
export function PageHead({ meta }: { meta: PageMeta }): JSX.Element {
  return (
    <Head title={meta.documentTitle}>
      <meta
        head-key="description"
        name="description"
        content={meta.description}
      />
      {meta.canonicalUrl ? (
        <link head-key="canonical" rel="canonical" href={meta.canonicalUrl} />
      ) : null}
      {meta.alternates.map(({ hreflang, href }) => (
        <link
          key={hreflang}
          head-key={`alternate-${hreflang}`}
          rel="alternate"
          // Head writes props out as attributes, by their own names. A spread
          // gives the lower-case hreflang that the HAML layout writes.
          {...{ hreflang }}
          href={href}
        />
      ))}

      <meta head-key="twitter:url" name="twitter:url" content={meta.url} />
      <meta
        head-key="twitter:title"
        name="twitter:title"
        content={meta.title}
      />
      <meta
        head-key="twitter:description"
        name="twitter:description"
        content={meta.description}
      />
      <meta
        head-key="twitter:image"
        name="twitter:image"
        content={meta.imageUrl}
      />

      {meta.structuredData ? (
        <script
          head-key="structured-data"
          type="application/ld+json"
          dangerouslySetInnerHTML={{ __html: meta.structuredData }}
        />
      ) : null}

      <meta head-key="og:title" property="og:title" content={meta.title} />
      <meta head-key="og:url" property="og:url" content={meta.url} />
      <meta head-key="og:image" property="og:image" content={meta.imageUrl} />
      <meta
        head-key="og:description"
        property="og:description"
        content={meta.description}
      />
    </Head>
  )
}
