/* eslint-disable testing-library/no-node-access -- These helpers work on plain HTML. */
import { copyToClipboard } from '@/utils/copyToClipboard'
import {
  addCodeHeads,
  handleCodeCopyClick,
  type CodeBlockClasses,
} from '@/utils/forum/code-blocks'

jest.mock('@/utils/copyToClipboard', () => ({ copyToClipboard: jest.fn() }))

const classes: CodeBlockClasses = {
  codeBlock: 'block',
  codeHead: 'head',
  codeCopy: 'copy',
  codeCopied: 'copied',
}

function build(html: string): HTMLElement {
  document.body.innerHTML = addCodeHeads(html, classes)
  return document.body
}

describe('addCodeHeads', () => {
  it('names the language of each block', () => {
    const body = build(
      '<pre><code class="language-csharp">a</code></pre><pre><code class="language-ruby">b</code></pre><pre><code>c</code></pre>'
    )

    expect(
      Array.from(body.querySelectorAll('.head > span')).map(
        (span) => span.textContent
      )
    ).toEqual(['C#', 'Ruby', ''])
  })

  it('shows no language for plain text, only the Copy button', () => {
    const body = build(
      '<pre><code class="language-plain">a</code></pre><pre><code class="language-plaintext">b</code></pre>'
    )

    expect(
      Array.from(body.querySelectorAll('.head > span')).map(
        (span) => span.textContent
      )
    ).toEqual(['', ''])
    expect(body.querySelectorAll('.head button')).toHaveLength(2)
  })

  it('leaves inline code alone', () => {
    const html = '<p>Use <code>puts</code>.</p>'
    expect(addCodeHeads(html, classes)).toBe(html)
  })

  it('leaves display math alone', () => {
    const html = '<pre data-math="display">x^2</pre>'
    expect(addCodeHeads(html, classes)).toBe(html)
  })
})

describe('handleCodeCopyClick', () => {
  it('copies the code and says so', () => {
    const body = build('<pre><code>x &lt; 1\n</code></pre>')
    const button = body.querySelector('button') as HTMLElement

    handleCodeCopyClick(button, classes)

    expect(copyToClipboard).toHaveBeenCalledWith('x < 1')
    expect(button).toHaveTextContent('Copied!')
  })
})
