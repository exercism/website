import type { Vim, OperatorFn, Pos } from '@replit/codemirror-vim'

type VimApi = typeof Vim
type IncrementArgs = { amount: number; progressive: boolean }

// The same number formats as the library's normal-mode CTRL-A.
const NUMBER = /(-?)(?:(0x)([\da-f]+)|(0b|0|)(\d+))/i
const BASES: Record<string, number> = { '0b': 2, '0': 8, '': 10, '0x': 16 }

// Adds `amount` to the first number in `text`, keeping its base and its
// leading zeros. For example, ("x 0x0f", 1) gives { index: 2, length: 4,
// replacement: '0x10' }.
export function incrementFirstNumber(text: string, amount: number) {
  const match = NUMBER.exec(text)
  if (!match) return null

  const [whole, sign, hexPrefix, hexDigits, otherPrefix, otherDigits] = match
  const prefix = hexPrefix ?? otherPrefix
  const digits = hexDigits ?? otherDigits
  const base = BASES[prefix.toLowerCase()]
  const number = parseInt(sign + digits, base) + amount

  let numberDigits = Math.abs(number).toString(base)
  if (prefix) numberDigits = numberDigits.padStart(digits.length, '0')

  return {
    index: match.index,
    length: whole.length,
    replacement: (number < 0 ? '-' : '') + prefix + numberDigits,
  }
}

// {Visual}CTRL-A and friends (Vim's `:help v_CTRL-A`). On each highlighted
// line, the first number in the highlighted text goes up by [count]. With
// `g`, each line's number goes up by [count] more than the line before, so
// four lines of "0." become 1., 2., 3. and 4. Lines with no number don't
// count towards the progression.
const visualIncrement: OperatorFn = (cm, operatorArgs, ranges) => {
  const { amount, progressive } = operatorArgs as unknown as IncrementArgs
  const count = (operatorArgs.repeat || 1) * amount
  let step = count

  const sorted = ranges
    .map(({ anchor, head }) =>
      isBefore(head, anchor)
        ? { from: head, to: anchor }
        : { from: anchor, to: head }
    )
    .sort((a, b) => a.from.line - b.from.line || a.from.ch - b.from.ch)

  sorted.forEach(({ from, to }) => {
    for (let line = from.line; line <= to.line; line++) {
      // A linewise selection ends at the start of the line after it.
      if (line === to.line && line > from.line && to.ch === 0) break

      const startCh = line === from.line ? from.ch : 0
      const lineText = cm.getLine(line)
      const endCh = line === to.line ? to.ch : lineText.length
      const change = incrementFirstNumber(lineText.slice(startCh, endCh), step)
      if (!change) continue

      const ch = startCh + change.index
      cm.replaceRange(
        change.replacement,
        { line, ch },
        { line, ch: ch + change.length }
      )
      if (progressive) step += count
    }
  })

  return sorted[0]?.from
}

function isBefore(a: Pos, b: Pos) {
  return a.line < b.line || (a.line === b.line && a.ch < b.ch)
}

let defined = false

export function defineVisualIncrement(Vim: VimApi) {
  if (defined) return
  defined = true

  Vim.defineOperator('visualIncrement', visualIncrement)

  const mappings: [string, IncrementArgs][] = [
    ['<C-a>', { amount: 1, progressive: false }],
    ['<C-x>', { amount: -1, progressive: false }],
    ['g<C-a>', { amount: 1, progressive: true }],
    ['g<C-x>', { amount: -1, progressive: true }],
  ]
  mappings.forEach(([keys, args]) =>
    Vim.mapCommand(keys, 'operator', 'visualIncrement', args, {
      context: 'visual',
      isEdit: true,
    })
  )
}
