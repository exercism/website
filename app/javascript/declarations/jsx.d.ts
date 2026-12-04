import type { JSX as ReactJSX } from 'react'

// React 19's types no longer declare a global JSX namespace. Our components
// use `JSX.Element` throughout, so this points the global name at React's.
declare global {
  namespace JSX {
    type Element = ReactJSX.Element
    type IntrinsicAttributes = ReactJSX.IntrinsicAttributes
  }
}
