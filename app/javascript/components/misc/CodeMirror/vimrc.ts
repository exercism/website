import type { Vim } from '@replit/codemirror-vim'

type VimApi = typeof Vim

type Command =
  | {
      type: 'map'
      lhs: string
      rhs: string
      context?: string
      noremap: boolean
    }
  | { type: 'unmap'; lhs: string; context?: string }

export type VimrcLine = { number: number; text: string }

// Vim's mapping commands. `map` and `noremap` apply in normal, visual and
// operator-pending mode, as they do in Vim.
const CONTEXTS: Record<string, string | undefined> = {
  '': undefined,
  n: 'normal',
  v: 'visual',
  x: 'visual',
  o: 'operatorPending',
  i: 'insert',
}
const MAP = /^([nvxoi]?)(map|noremap|unmap)$/

// Key names as the vim package writes them. Vim itself ignores their case,
// so <space>, <C-F> and <cr> all work in a vimrc.
const KEY_NAMES = Object.fromEntries(
  [
    'Space',
    'CR',
    'Esc',
    'BS',
    'Del',
    'Tab',
    'Left',
    'Right',
    'Up',
    'Down',
    'Home',
    'End',
    'PageUp',
    'PageDown',
    'Ins',
  ].map((name) => [name.toLowerCase(), name])
)
Object.assign(KEY_NAMES, {
  enter: 'CR',
  return: 'CR',
  escape: 'Esc',
  backspace: 'BS',
  delete: 'Del',
  insert: 'Ins',
})

export function normalizeKeys(keys: string): string {
  return keys.replace(/<((?:[csma]-)*)(\w+)>/gi, (whole, modifiers, name) => {
    if (!modifiers && name.length === 1) return whole

    const key =
      name.length === 1
        ? name.toLowerCase()
        : KEY_NAMES[name.toLowerCase()] ?? name

    return `<${modifiers.toUpperCase()}${key}>`
  })
}

function parseLine(line: string): Command | null {
  const [name, lhs, ...rest] = line.split(/\s+/)
  const match = MAP.exec(name)
  if (!match || !lhs) return null

  const context = CONTEXTS[match[1]]
  if (match[2] === 'unmap') {
    if (rest.length > 0) return null

    return { type: 'unmap', lhs: normalizeKeys(lhs), context }
  }

  if (rest.length === 0) return null

  return {
    type: 'map',
    lhs: normalizeKeys(lhs),
    rhs: normalizeKeys(rest.join(' ')),
    context,
    noremap: match[2] !== 'map',
  }
}

// Reads a vimrc, one command per line. Blank lines and comments (lines
// starting with ") are ignored, and every other line that isn't a
// supported mapping command is returned as skipped.
export function parseVimrc(vimrc: string): {
  commands: Command[]
  skipped: VimrcLine[]
} {
  const commands: Command[] = []
  const skipped: VimrcLine[] = []

  vimrc.split(/\r?\n/).forEach((text, index) => {
    const line = text.trim().replace(/^:+/, '')
    if (line === '' || line.startsWith('"')) return

    const command = parseLine(line)
    if (command) commands.push(command)
    else skipped.push({ number: index + 1, text })
  })

  return { commands, skipped }
}

// Mappings live on the shared Vim object, so they apply to every editor on
// the page. Removing the previous vimrc's mappings before adding the new
// ones lets a student change their vimrc without reloading.
let applied: { lhs: string; context?: string }[] = []

export function applyVimrc(vim: VimApi, vimrc: string): void {
  applied.forEach(({ lhs, context }) => vim.unmap(lhs, context as string))
  applied = []

  parseVimrc(vimrc).commands.forEach((command) => {
    try {
      if (command.type === 'unmap') {
        vim.unmap(command.lhs, command.context as string)
      } else {
        if (command.noremap) {
          vim.noremap(command.lhs, command.rhs, command.context as string)
        } else {
          vim.map(command.lhs, command.rhs, command.context as string)
        }
        applied.push({ lhs: command.lhs, context: command.context })
      }
    } catch {
      // The package rejects a mode on an ex mapping such as `nmap :W :w`.
    }
  })
}
