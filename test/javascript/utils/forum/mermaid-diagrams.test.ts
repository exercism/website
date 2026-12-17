/* eslint-disable testing-library/no-node-access -- These helpers work on plain HTML. */
import mermaid from 'mermaid'
import { copyToClipboard } from '@/utils/copyToClipboard'
import { addCodeHeads, handleCodeCopyClick } from '@/utils/forum/code-blocks'
import {
  currentDiagramTheme,
  drawDiagrams,
  handleDiagramToggleClick,
  MAX_DIAGRAMS,
  MAX_SOURCE_LENGTH,
  type DiagramClasses,
} from '@/utils/forum/mermaid-diagrams'

jest.mock('@/utils/copyToClipboard', () => ({ copyToClipboard: jest.fn() }))

jest.mock('mermaid', () => ({
  __esModule: true,
  default: { initialize: jest.fn(), render: jest.fn() },
}))

const mockRender = mermaid.render as jest.Mock
const mockInitialize = mermaid.initialize as jest.Mock

const classes: DiagramClasses = {
  codeBlock: 'block',
  codeHead: 'head',
  diagram: 'diagram',
  diagramError: 'diagram-error',
  diagramToggle: 'toggle',
}

const codeClasses = {
  codeBlock: 'block',
  codeHead: 'head',
  codeCopy: 'copy',
  codeCopied: 'copied',
}

// Every test uses its own sources, as drawings are cached for the page.
let sourceNumber = 0
function uniqueSource(): string {
  sourceNumber += 1
  return `graph TD\n  A${sourceNumber} --> B`
}

function mermaidBlock(source: string): string {
  return `<pre><code class="language-mermaid">${source}</code></pre>`
}

function build(html: string): HTMLElement {
  document.body.innerHTML = `<div id="root">${addCodeHeads(
    html,
    codeClasses
  )}</div>`
  return document.getElementById('root')!
}

// Diagrams are drawn one after another, each a few promises long.
async function settle() {
  for (let i = 0; i < 200; i++) {
    await Promise.resolve()
  }
}

describe('drawDiagrams', () => {
  beforeEach(() => {
    jest.clearAllMocks()
    document.body.className = 'theme-light'
    mockRender.mockImplementation((id: string, source: string) =>
      Promise.resolve({
        svg: `<svg id="${id}"><text>${source.length}</text></svg>`,
        diagramType: 'flowchart-v2',
      })
    )
  })

  it('draws each diagram under its source, and hides the source', async () => {
    const root = build(mermaidBlock(uniqueSource()))
    drawDiagrams(root, classes)
    await settle()

    const block = root.querySelector<HTMLElement>('.block')!
    const figure = block.querySelector('pre + .diagram')!
    expect(figure.querySelector('svg')).not.toBeNull()
    expect(figure.getAttribute('role')).toBe('img')
    expect(figure.getAttribute('aria-label')).toBe('Flowchart')
    expect(block.dataset.diagramState).toBe('shown')
  })

  it('keeps the source out of sight until a new diagram is drawn', async () => {
    const root = build(mermaidBlock(uniqueSource()))
    drawDiagrams(root, classes)

    const block = root.querySelector<HTMLElement>('.block')!
    expect(block.dataset.diagramState).toBe('pending')
    await settle()
    expect(block.dataset.diagramState).toBe('shown')
  })

  it('uses the strict security settings, and stops diagrams changing them', async () => {
    const root = build(mermaidBlock(uniqueSource()))
    drawDiagrams(root, classes)
    await settle()

    const config = mockInitialize.mock.calls[0][0]
    expect(config).toMatchObject({
      startOnLoad: false,
      securityLevel: 'strict',
      htmlLabels: false,
      maxTextSize: MAX_SOURCE_LENGTH,
    })
    expect(config.secure).toEqual(
      expect.arrayContaining(['securityLevel', 'htmlLabels', 'theme'])
    )
  })

  it('follows the site’s theme', async () => {
    document.body.className = 'theme-dark'
    const root = build(mermaidBlock(uniqueSource()))
    drawDiagrams(root, classes)
    await settle()

    expect(mockInitialize.mock.calls[0][0].theme).toBe('dark')
  })

  it('stops a diagram shrinking until its text is too small to read', async () => {
    mockRender.mockResolvedValue({
      svg: '<svg style="max-width: 400px;"></svg>',
      diagramType: 'sequence',
    })
    const root = build(mermaidBlock(uniqueSource()))
    drawDiagrams(root, classes)
    await settle()

    expect(root.querySelector('.diagram svg')!.getAttribute('style')).toContain(
      'min-width: calc(400px * 0.75)'
    )
  })

  it('names a diagram by its own title and description', async () => {
    mockRender.mockResolvedValue({
      svg: '<svg><title>Login flow</title><desc>How a user signs in</desc></svg>',
      diagramType: 'sequence',
    })
    const root = build(mermaidBlock(uniqueSource()))
    drawDiagrams(root, classes)
    await settle()

    expect(root.querySelector('.diagram')!.getAttribute('aria-label')).toBe(
      'Login flow. How a user signs in'
    )
  })

  it('shows Mermaid’s message and keeps the source for an invalid diagram', async () => {
    mockRender.mockRejectedValue(new Error('Parse error on line 2'))
    const root = build(mermaidBlock(uniqueSource()))
    drawDiagrams(root, classes)
    await settle()

    const block = root.querySelector<HTMLElement>('.block')!
    expect(block.dataset.diagramState).toBe('error')
    expect(block.querySelector('.diagram-error')!.textContent).toContain(
      'Parse error on line 2'
    )
    expect(block.querySelector('[data-diagram-toggle]')).toBeNull()
  })

  it('refuses a diagram that is too long without loading it into Mermaid', async () => {
    const root = build(mermaidBlock('a'.repeat(MAX_SOURCE_LENGTH + 1)))
    drawDiagrams(root, classes)
    await settle()

    expect(mockRender).not.toHaveBeenCalled()
    expect(root.querySelector('.diagram-error')!.textContent).toContain(
      '10,000 characters'
    )
  })

  it('draws only the first diagrams of a post', async () => {
    const blocks = Array.from({ length: MAX_DIAGRAMS + 2 }, () =>
      mermaidBlock(uniqueSource())
    )
    const root = build(blocks.join(''))
    drawDiagrams(root, classes)
    await settle()

    expect(mockRender).toHaveBeenCalledTimes(MAX_DIAGRAMS)
    expect(root.querySelectorAll('.diagram')).toHaveLength(MAX_DIAGRAMS)
  })

  it('leaves other code blocks alone', async () => {
    const root = build('<pre><code class="language-ruby">puts 1</code></pre>')
    drawDiagrams(root, classes)
    await settle()

    expect(mockRender).not.toHaveBeenCalled()
    expect(root.querySelector('[data-diagram]')).toBeNull()
  })

  it('draws a cached diagram at once', async () => {
    const source = uniqueSource()
    drawDiagrams(build(mermaidBlock(source)), classes)
    await settle()

    const again = build(mermaidBlock(source))
    drawDiagrams(again, classes)
    expect(again.querySelector('.diagram svg')).not.toBeNull()
    expect(mockRender).toHaveBeenCalledTimes(1)
  })

  it('keeps the last drawing through several changes until the new one is ready', async () => {
    const root = build(mermaidBlock(uniqueSource()))
    drawDiagrams(root, classes)
    await settle()
    const firstDrawing = root.querySelector('.diagram')!.innerHTML

    let cancel = () => {}
    for (let i = 0; i < 3; i++) {
      cancel()
      root.innerHTML = addCodeHeads(mermaidBlock(uniqueSource()), codeClasses)
      cancel = drawDiagrams(root, classes)

      const figure = root.querySelector('.diagram')!
      expect(figure.innerHTML).toBe(firstDrawing)
      expect(figure.hasAttribute('data-stale')).toBe(true)
    }

    await settle()
    const figure = root.querySelector('.diagram')!
    expect(figure.innerHTML).not.toBe(firstDrawing)
    expect(figure.hasAttribute('data-stale')).toBe(false)
  })

  it('shows nothing once cancelled', async () => {
    const root = build(mermaidBlock(uniqueSource()))
    const cancel = drawDiagrams(root, classes)
    cancel()
    await settle()

    expect(root.querySelector('[data-diagram]')).toBeNull()
  })
})

describe('handleDiagramToggleClick', () => {
  it('switches between the diagram and its source', async () => {
    const root = build(mermaidBlock(uniqueSource()))
    drawDiagrams(root, classes)
    await settle()

    const block = root.querySelector<HTMLElement>('.block')!
    const toggle = block.querySelector<HTMLElement>('[data-diagram-toggle]')!
    expect(toggle.textContent).toBe('Show source')

    handleDiagramToggleClick(toggle)
    expect(block.dataset.diagramState).toBe('source')
    expect(toggle.textContent).toBe('Show diagram')

    handleDiagramToggleClick(toggle)
    expect(block.dataset.diagramState).toBe('shown')
    expect(toggle.textContent).toBe('Show source')
  })
})

describe('copying a diagram', () => {
  it('copies the diagram’s source while the diagram is shown', async () => {
    const source = uniqueSource()
    const root = build(mermaidBlock(source))
    drawDiagrams(root, classes)
    await settle()

    const block = root.querySelector<HTMLElement>('.block')!
    expect(block.dataset.diagramState).toBe('shown')
    handleCodeCopyClick(block.querySelector('[data-copy-code]')!, codeClasses)

    expect(copyToClipboard).toHaveBeenCalledWith(source)
  })
})

describe('currentDiagramTheme', () => {
  it.each([
    ['theme-light', 'light'],
    ['theme-sepia', 'sepia'],
    ['theme-dark', 'dark'],
    ['theme-accessibility-dark', 'light'],
  ])('reads %s as %s', (className, theme) => {
    document.body.className = className
    expect(currentDiagramTheme()).toBe(theme)
  })
})
