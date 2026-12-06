import React from 'react'

// Opens the place on the site where the post is shown.
export function ContextLink({
  url,
}: {
  url: string | null
}): JSX.Element | null {
  if (!url) return null

  return (
    <a href={url} target="_blank" rel="noopener noreferrer">
      View in context
    </a>
  )
}
