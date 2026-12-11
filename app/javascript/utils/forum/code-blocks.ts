import i18n from '@/i18n/i18n'
import { copyToClipboard } from '@/utils/copyToClipboard'

export type CodeBlockClasses = Record<
  'codeBlock' | 'codeHead' | 'codeCopy' | 'codeCopied',
  string
>

const COPIED_MS = 1600

// The renderer gives a block with no language the class `language-plain`.
const PLAIN_TEXT = ['plain', 'plaintext', 'text', 'txt']

// Languages whose name isn't their code with a capital letter.
const LANGUAGE_NAMES: Record<string, string> = {
  bash: 'Shell',
  cpp: 'C++',
  cs: 'C#',
  csharp: 'C#',
  css: 'CSS',
  fsharp: 'F#',
  html: 'HTML',
  javascript: 'JavaScript',
  js: 'JavaScript',
  json: 'JSON',
  md: 'Markdown',
  objectivec: 'Objective-C',
  php: 'PHP',
  py: 'Python',
  rb: 'Ruby',
  rs: 'Rust',
  sh: 'Shell',
  shell: 'Shell',
  sql: 'SQL',
  ts: 'TypeScript',
  typescript: 'TypeScript',
  vb: 'Visual Basic',
  vbnet: 'Visual Basic',
  xml: 'XML',
  yaml: 'YAML',
  yml: 'YAML',
}

const icon = (paths: string) =>
  `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${paths}</svg>`
// The second one, a tick, only shows once the code is copied.
const COPY_ICONS =
  icon(
    '<rect width="14" height="14" x="8" y="8" rx="2"/><path d="M4 16c-1.1 0-2-.9-2-2V4c0-1.1.9-2 2-2h10c1.1 0 2 .9 2 2"/>'
  ) + icon('<path d="M20 6 9 17l-5-5"/>')

/**
 * Puts each code block of a post in a box, under a bar with its language and a
 * Copy button. A block of plain text has no language in its bar. It works on the HTML, so the server renders the bar too and the
 * page doesn't move when its JavaScript runs. The HTML is already scrubbed, and
 * the language is limited to safe characters. Display math is a <pre> too, and
 * gets no bar.
 */
export function addCodeHeads(html: string, classes: CodeBlockClasses): string {
  const copyCode = i18n.t('utils/forum/code-blocks.ts:copyCode')
  return html.replace(/<pre[^>]*>[\s\S]*?<\/pre>/g, (pre) => {
    // Display math (utils/forum/math.ts) is drawn in its place.
    if (pre.startsWith('<pre data-math=')) {
      return pre
    }
    const language = pre.match(/^<pre[^>]*>\s*<code[^>]*language-([\w+#.-]+)/)
    return (
      `<div class="${classes.codeBlock}"><div class="${classes.codeHead}">` +
      `<span>${language ? languageName(language[1]) : ''}</span>` +
      `<button type="button" class="${classes.codeCopy}" data-copy-code title="${copyCode}">` +
      `${COPY_ICONS}<span class="sr-only" role="status">${copyCode}</span></button></div>${pre}</div>`
    )
  })
}

// Copies the code, for a click on a Copy button. The button then says "Copied!"
// for a moment.
export function handleCodeCopyClick(
  target: EventTarget,
  classes: CodeBlockClasses
): void {
  const button = (target as Element).closest<HTMLElement>('[data-copy-code]')
  const code = button?.parentElement?.nextElementSibling?.textContent
  const label = button?.querySelector('span')
  if (!button || !label || !code) {
    return
  }
  copyToClipboard(code.replace(/\n$/, ''))
  label.textContent = i18n.t('utils/forum/code-blocks.ts:copied')
  button.classList.add(classes.codeCopied)
  setTimeout(() => {
    label.textContent = i18n.t('utils/forum/code-blocks.ts:copyCode')
    button.classList.remove(classes.codeCopied)
  }, COPIED_MS)
}

function languageName(language: string): string {
  const key = language.toLowerCase()
  if (PLAIN_TEXT.includes(key)) {
    return ''
  }
  return LANGUAGE_NAMES[key] ?? key.charAt(0).toUpperCase() + key.slice(1)
}
