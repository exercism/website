import React from 'react'
import { createRoot } from 'react-dom/client'
import { whenLocaleReady } from '../i18n/i18n'
import { Tooltip } from '../components/misc/Tooltip'
import { QueryClientProvider } from '@tanstack/react-query'
import {
  isChunkLoadError,
  safeReloadForChunkError,
} from './chunk-load-error-handler'
import { initSentry, ErrorBoundary, chunkErrorFallback } from './sentry'

type GeneratorFunc = (data: any, elem: HTMLElement) => JSX.Element
type Mappings = Record<string, GeneratorFunc>

type TurboFrameRenderDetail = {
  fetchResponse: {
    response: {
      headers: {
        get: (name: string) => string | null
      }
    }
  }
}

initSentry()

// Reload the page when a dynamic import fails due to stale chunks after deployment.
// This catches failures that occur outside React's error boundary tree.
window.addEventListener('unhandledrejection', (event) => {
  if (isChunkLoadError(event.reason)) {
    event.preventDefault()
    safeReloadForChunkError()
  }
})

// Asynchronously appends a stylesheet to the head and resolves
// the promise when it's finished loading.
const loadStylesheet = function (url: string): Promise<void> {
  return new Promise((resolve, reject) => {
    const link = document.createElement('link')
    link.type = 'text/css'
    link.rel = 'stylesheet'
    link.onload = () => resolve()
    link.onerror = () => reject(new Error(`Failed to load stylesheet: ${url}`))
    link.href = url

    document.getElementsByTagName('head')[0].appendChild(link)
  })
}

function initEventListeners() {
  // As we have conditional stylesheets per page, we need to extract and
  // render those when the frame changes. We want the CSS to load BEFORE
  // then HTML renders, so we get any stylesheets downloaded and THEN render
  // continnue processing the frame render.
  document.addEventListener('turbo:before-frame-render', (e: Event) => {
    if (!(e instanceof CustomEvent)) return

    const hrefs = Array.from(
      e.detail.newFrame.querySelectorAll('link[rel="stylesheet"]')
    )
      .map((link) => (link as HTMLLinkElement).getAttribute('href'))
      .filter((href): href is string => href != null && href.length > 0)

    // If we have no stylesheets, just continue
    if (hrefs.length == 0) {
      return
    }

    // Pause rendering until stylesheets are loaded
    e.preventDefault()

    // Load stylesheets in parallel asynchronously
    const promises = hrefs.map((href) => loadStylesheet(href))

    // When they're all loaded (or if any fail), resume rendering.
    // Use allSettled so a failed stylesheet never blocks the Turbo frame.
    Promise.allSettled(promises).then(() => e.detail.resume())
  })

  // Turbo doesn't change the page title when it swaps in a frame, so the
  // frame layout carries the new page's title in data-page-title.
  document.addEventListener('turbo:before-frame-render', (e: Event) => {
    if (!(e instanceof CustomEvent)) return

    const title = e.detail.newFrame.dataset.pageTitle
    if (title) {
      document.title = title
    }
  })

  // This changes any extra things that need changing from the
  // turbo frame, such as the body class
  document.addEventListener('turbo:frame-render', (e) => {
    const event = e as CustomEvent<TurboFrameRenderDetail>
    const bodyClass = event.detail.fetchResponse.response.headers.get(
      'exercism-body-class'
    )
    if (!bodyClass) return

    // A signed-out visitor's theme lives in their browser, not in the server's body class
    const theme = document.body.className.match(/theme-\S+/)?.[0]
    document.body.className =
      theme && bodyClass.includes('user-signed_out')
        ? bodyClass.replace(/theme-\S+/, theme)
        : bodyClass
  })

  document.addEventListener('turbo:before-fetch-request', () => {
    setTurboStyle('* { cursor:wait !important }')
  })

  document.addEventListener('turbo:before-render', () => {
    window.scrollTo({
      top: 0,
      left: 0,
      behavior: 'auto',
    })
    setTurboStyle('')
  })

  // When a response doesn't contain the expected <turbo-frame> (e.g. a 502
  // from infrastructure), fall back to a full page visit so the user sees
  // the actual error page instead of a broken frame.
  document.addEventListener('turbo:frame-missing', (e: Event) => {
    if (!(e instanceof CustomEvent)) return
    e.preventDefault()
    setTurboStyle('')
    e.detail.visit(e.detail.response)
  })
}

/********************************************************/
/** Add a loading cursor when a turbo-frame is loading **/
/********************************************************/
const styleElemId = 'turbo-style'
const setTurboStyle = (style: string) => {
  let styleElem = document.getElementById(styleElemId)
  if (!styleElem) {
    styleElem = document.createElement('style')
    styleElem.id = styleElemId
    document.head.appendChild(styleElem)
  }
  styleElem.textContent = style
}

export function initReact(mappings: Mappings): void {
  const renderThings = () =>
    whenLocaleReady(() => {
      renderComponents(document.body, mappings)
      renderTooltips(document.body, mappings)
    })

  // This adds rendering for all future turbo clicks
  document.addEventListener('turbo:load', () => {
    renderThings()
  })

  // This renders if turbo has already finished at the
  // point at which this calls. See packs/core.tsx
  if (window.turboLoaded) {
    renderThings()
  }
}

let googleTranslatePatched = false

function onGoogleTranslateDetected(): void {
  if (googleTranslatePatched) return
  googleTranslatePatched = true

  // See: https://github.com/facebook/react/issues/11538#issuecomment-417504600
  if (typeof Node === 'function' && Node.prototype) {
    const originalRemoveChild: (child: Node) => Node =
      Node.prototype.removeChild
    Node.prototype.removeChild = function <T extends Node>(
      this: Node,
      child: T
    ): T {
      if (child.parentNode !== this) {
        if (console) {
          console.error(
            'Cannot remove a child from a different parent',
            child,
            this
          )
        }
        return child
      }
      return originalRemoveChild.apply(this, [child]) as T
    }

    const originalInsertBefore: (
      newNode: Node,
      referenceNode: Node | null
    ) => Node = Node.prototype.insertBefore
    Node.prototype.insertBefore = function <T extends Node>(
      this: Node,
      newNode: T,
      referenceNode: Node | null
    ): T {
      if (referenceNode && referenceNode.parentNode !== this) {
        if (console) {
          console.error(
            'Cannot insert before a reference node from a different parent',
            referenceNode,
            this
          )
        }
        return newNode
      }
      return originalInsertBefore.apply(this, [newNode, referenceNode]) as T
    }
  }
}

// Currently only Chrome produces this React bug, so let's not use this piece of code on other browsers
if (/Chrome/.test(navigator.userAgent)) {
  // We need to use MutationObserver here because translating almost only happens as a DOM mutation
  const observer = new MutationObserver((mutations) => {
    mutations.forEach((mutation) => {
      if (
        mutation.type === 'attributes' &&
        mutation.attributeName === 'class'
      ) {
        const htmlElement = document.documentElement
        const hasTranslationClasses =
          htmlElement.classList.contains('translated-ltr') ||
          htmlElement.classList.contains('translated-rtl')

        if (hasTranslationClasses) {
          onGoogleTranslateDetected()
        }
      }
    })
  })

  observer.observe(document.documentElement, {
    attributes: true,
    attributeFilter: ['class'],
  })
}

const roots = new WeakMap()
const eventListeners = new WeakSet()

const render = (elem: HTMLElement, component: React.ReactNode) => {
  let root = roots.get(elem)
  if (!root) {
    root = createRoot(elem)
    roots.set(elem, root)
  }

  root.render(
    <React.StrictMode>
      <QueryClientProvider client={window.queryClient}>
        <ErrorBoundary fallback={chunkErrorFallback}>{component}</ErrorBoundary>
      </QueryClientProvider>
    </React.StrictMode>
  )

  // make sure we only add the event listener once per element
  if (!eventListeners.has(elem)) {
    eventListeners.add(elem)
    document.addEventListener('turbo:before-frame-render', () => {
      if (elem.dataset.persistent === 'true') return
      const rootToCleanup = roots.get(elem)
      if (rootToCleanup) {
        rootToCleanup.unmount()
        roots.delete(elem)
        eventListeners.delete(elem)
      }
    })
  }
}

export function renderComponents(
  parentElement: HTMLElement,
  mappings: Mappings
): void {
  if (!parentElement) {
    parentElement = document.body
  }
  if (!parentElement) return
  // As getElementsByClassName returns a live collection, it is recommended to use Array.from
  // when iterating through it, otherwise the number of elements may change mid-loop.
  const elems = Array.from(
    parentElement.getElementsByClassName('c-react-component')
  )
  for (const elem of elems) {
    // dataset doesn't exist on type `Element`
    if (!(elem instanceof HTMLElement)) continue

    if (
      elem.dataset.persistent === 'true' &&
      elem.dataset.rendered === 'true'
    ) {
      continue
    }

    const reactId = elem.dataset['reactId']
    const reactData = elem.dataset.reactData
    const generator = reactId ? mappings[reactId] : null

    if (reactId && generator && reactData) {
      const data = JSON.parse(reactData)
      render(elem, generator(data, elem))
      if (elem.dataset.persistent === 'true') {
        elem.dataset.rendered = 'true'
      }
    }
  }
}

function renderTooltips(parentElement: HTMLElement, mappings: Mappings) {
  if (!parentElement) {
    parentElement = document.body
  }
  if (!parentElement) return
  parentElement
    .querySelectorAll('[data-tooltip-type][data-endpoint]')
    .forEach((elem) => renderTooltip(mappings, elem as HTMLElement))
}

function renderTooltip(mappings: Mappings, elem: HTMLElement) {
  const name = elem.dataset['tooltipType'] + '-tooltip'
  const generator = mappings[name]

  if (!generator) {
    return
  }
  const component = generator(elem.dataset, elem)

  const tooltipElem = document.createElement('span')
  elem.insertAdjacentElement('afterend', tooltipElem)

  const renderReactComponents = elem.dataset.renderReactComponents === 'true'

  render(
    tooltipElem,
    <Tooltip
      interactive={elem.dataset.interactive === 'true'}
      content={component}
      reference={elem}
      onContentChange={
        renderReactComponents
          ? (tooltip) => renderNewComponents(tooltip, mappings)
          : undefined
      }
    />
  )
}

// Tooltips fetch their HTML after they open, so render any React components
// in it once it arrives. Rendering a component changes the tooltip's DOM again,
// so skip the work unless there is a component that hasn't been rendered.
function renderNewComponents(parentElement: HTMLElement, mappings: Mappings) {
  const hasNewComponents = Array.from(
    parentElement.getElementsByClassName('c-react-component')
  ).some((elem) => !roots.has(elem))

  if (hasNewComponents) renderComponents(parentElement, mappings)
}

initEventListeners()
