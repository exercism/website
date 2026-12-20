import fs from 'fs'
import path from 'path'
import React from 'react'
import { render, screen, within } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import hljs from 'highlight.js/lib/core'
import {
  highlightAll,
  highlightAllAlways,
  useHighlighting,
} from '../../../app/javascript/utils/highlight'
import { grammars } from '../../../app/javascript/utils/highlight-grammars'

test('highlightAll() highlights code snippets', async () => {
  const expected = document.createElement('div')
  expected.innerHTML = `
    <pre>
      <code class="ruby hljs language-ruby" data-highlighted="true">
        <span class="hljs-keyword">class</span>
        <span class="hljs-title class_">Dog</span>
        <span class="hljs-keyword">end</span>
      </code>
    </pre>
  `

  const actual = document.createElement('div')
  actual.innerHTML = `
    <pre>
      <code class="ruby">
        class Dog
        end
      </code>
    </pre>
  `
  await highlightAll(actual)

  expect(removeFormatting(actual.innerHTML)).toEqual(
    removeFormatting(expected.innerHTML)
  )
})

test('highlightAll() highlights code snippets with line numbers', async () => {
  const expected = document.createElement('div')
  expected.innerHTML = `
    <pre>
      <code class="ruby hljs language-ruby" data-highlight-line-numbers data-highlight-line-number-start="2" data-highlighted="true">
        <ul>
          <li>
            <div class="idx">2</div>
            <div class="loc">
              <span class="hljs-keyword">class</span>
              <span class="hljs-title class_">Dog</span>
            </div>
          </li>
          <li>
            <div class="idx">3</div>
            <div class="loc">
              <span class="hljs-keyword">end</span>
            </div>
          </li>
        </ul>
      </code>
    </pre>
  `

  const actual = document.createElement('div')
  actual.innerHTML = `
    <pre>
      <code class="ruby" data-highlight-line-numbers data-highlight-line-number-start="2">class Dog
        end</code>
    </pre>
  `

  await highlightAll(actual)

  expect(removeFormatting(actual.innerHTML)).toEqual(
    removeFormatting(expected.innerHTML)
  )
})

test('highlightAll() highlights multiline blocks correctly', async () => {
  const expected = document.createElement('div')
  expected.innerHTML = `
    <pre>
      <code class="javascript hljs language-javascript" data-highlight-line-numbers data-highlighted="true">
        <ul>
          <li>
            <div class="idx">1</div>
            <div class="loc">
              <span class="hljs-comment">
                <span class="hljs-comment">/*</span>
              </span>
            </td>
          </li>
          <li>
            <div class="idx">2</div>
            <div class="loc">
              <span class="hljs-comment">Multi</span>
            </div>
          </li>
          <li>
            <div class="idx">3</div>
            <div class="loc">
              <span class="hljs-comment">line comments</span>
            </div>
          </li>
          <li>
            <div class="idx">4</div>
            <div class="loc">
              <span class="hljs-comment">*/</span>
            </div>
          </li>
        </ul>
      </code>
    </pre>
  `

  const actual = document.createElement('div')
  actual.innerHTML = `
    <pre>
      <code class="javascript" data-highlight-line-numbers>/*
          Multi
          line comments
        */</code>
    </pre>
  `
  await highlightAll(actual)

  expect(removeFormatting(actual.innerHTML)).toEqual(
    removeFormatting(expected.innerHTML)
  )
})

test('useHighlighting() adds highlighting to components', async () => {
  const Component = () => {
    const parentRef = useHighlighting()

    return (
      <div ref={parentRef}>
        <pre>
          <code className="ruby">class Dog end</code>
        </pre>
      </div>
    )
  }
  render(<Component />)

  expect(await screen.findByText('class')).toHaveAttribute(
    'class',
    'hljs-keyword'
  )
})

test.each([
  ['odin', 'main :: proc() {}'],
  ['sqlite', 'SELECT * FROM users;'],
  ['euphoria', 'integer x = 1'],
  ['factor', ': square ( x -- y ) dup * ;'],
  ['8th', ': square dup n:* ;'],
  ['roc', 'main = Stdout.line! "Hi"'],
  ['yamlscript', '!YS-v0\ndefn main(): say("Hi")'],
  ['raku', 'my $x = 1; say $x;'],
  ['cairo', 'fn main() -> felt252 { 1 }'],
  ['vlang', 'fn main() { println("Hi") }'],
  ['purescript', 'main = log "Hi"'],
  ['unison', 'square x = x * x'],
  ['idris', 'square : Int -> Int'],
  ['cfml', 'component { function f() { return 1; } }'],
  ['racket', '(define (square x) (* x x))'],
  ['lfe', '(defun square (x) (* x x))'],
  ['rescript', 'let x = 1'],
  ['j', 'mean=: +/ % #  NB. average'],
  ['dyalog-apl', 'Square←{⍵×⍵}'],
  ['rexx', "say 'Hi'"],
])('loads and highlights %s', async (language, code) => {
  const { element, code: block } = codeBlock(language, code)
  await highlightAll(element)

  expect(hljs.getLanguage(language)).toBeDefined()
  expect(block.innerHTML).toContain('hljs-')
})

test('highlightAll() resolves aliases to their grammar', async () => {
  const { element, code } = codeBlock('golang', 'func main() {}')
  await highlightAll(element)

  expect(hljs.getLanguage('go')).toBeDefined()
  expect(code.innerHTML).toContain('hljs-keyword')
})

test('highlightAll() reads a bare class name as the language', async () => {
  const { element, code } = codeBlock('elixir', 'defmodule Foo do end')
  code.className = 'elixir'
  await highlightAll(element)

  expect(code.innerHTML).toContain('hljs-keyword')
})

test('highlightAll() imports each grammar only once', async () => {
  const load = jest.spyOn(grammars.haskell, 'load')

  const first = codeBlock('haskell', 'main = putStrLn "Hi"')
  const second = codeBlock('hs', 'main = putStrLn "Hi"')
  await Promise.all([highlightAll(first.element), highlightAll(second.element)])
  await highlightAll(codeBlock('haskell', 'x = 1').element)

  expect(load).toHaveBeenCalledTimes(1)
  expect(first.code.innerHTML).toContain('hljs-')
  expect(second.code.innerHTML).toContain('hljs-')
})

test('highlightAll() highlights synchronously once a grammar is loaded', async () => {
  await highlightAll(codeBlock('python', 'def f(): pass').element)

  const { element, code } = codeBlock('python', 'def g(): pass')
  highlightAll(element)

  expect(code.innerHTML).toContain('hljs-keyword')
})

test('highlightAll() loads the grammars a grammar embeds', async () => {
  expect(hljs.getLanguage('julia')).toBeUndefined()

  const { element, code } = codeBlock('julia-repl', 'julia> function f() end')
  await highlightAll(element)

  expect(hljs.getLanguage('julia')).toBeDefined()
  expect(code.innerHTML).toContain('<span class="hljs-keyword">function</span>')
})

test.each(['plaintext', 'not-a-language'])(
  'highlightAll() leaves %s as plain text',
  async (language) => {
    const log = jest.spyOn(console, 'log').mockImplementation(() => {})
    const { element, code } = codeBlock(language, 'def f(): pass')
    await highlightAll(element)

    expect(code.textContent).toEqual('def f(): pass')
    expect(code.innerHTML).not.toContain('hljs-')
    expect(code.dataset.highlighted).toEqual('true')
    log.mockRestore()
  }
)

test('highlightAllAlways() highlights a block again', async () => {
  const { element, code } = codeBlock('ruby', 'class Dog end')
  await highlightAll(element)
  code.textContent = 'module Cat end'

  await highlightAllAlways(element)

  expect(code.innerHTML).toContain('<span class="hljs-keyword">module</span>')
})

test('highlightAll() keeps line numbers when a grammar fails to load', async () => {
  const load = jest
    .spyOn(grammars.kotlin, 'load')
    .mockRejectedValueOnce(new Error('Failed to fetch'))
  const log = jest.spyOn(console, 'log').mockImplementation(() => {})

  const failed = codeBlock('kotlin', 'fun main() {}\nval x = 1')
  failed.code.dataset.highlightLineNumbers = 'true'
  await highlightAll(failed.element)

  expect(within(failed.code).getAllByRole('listitem')).toHaveLength(2)
  expect(failed.code.innerHTML).not.toContain('hljs-')
  expect(failed.code.dataset.highlighted).toEqual('true')
  log.mockRestore()

  // The next block to need the grammar tries to load it again.
  const retried = codeBlock('kotlin', 'fun main() {}')
  await highlightAll(retried.element)

  expect(load).toHaveBeenCalledTimes(2)
  expect(retried.code.innerHTML).toContain('hljs-keyword')
})

test('every grammar shipped with highlight.js can be loaded', () => {
  const builtIn = fs
    .readdirSync(
      path.dirname(require.resolve('highlight.js/lib/languages/ruby'))
    )
    .filter((file) => file.endsWith('.js') && !file.endsWith('.js.js'))
    .map((file) => file.replace(/\.js$/, ''))

  // If this fails after upgrading highlight.js, run `pnpm highlight-grammars`.
  expect(builtIn.filter((name) => !(name in grammars))).toEqual([])
})

function codeBlock(language, text) {
  const code = document.createElement('code')
  code.className = `language-${language}`
  code.textContent = text
  const pre = document.createElement('pre')
  pre.append(code)
  const element = document.createElement('div')
  element.append(pre)
  return { element, code }
}

function removeFormatting(html) {
  return html.replace(/\n| /g, '')
}
