import { EditorState } from '@codemirror/state'
import { EditorView } from '@codemirror/view'
import { basicSetup } from 'codemirror'
import { Vim, getCM } from '@replit/codemirror-vim'
import {
  keybindingsCompartment,
  loadKeybindings,
  reconfigureKeybindings,
} from '@/components/misc/CodeMirror/keybindingsCompartment'
import { incrementFirstNumber } from '@/components/misc/CodeMirror/vimVisualIncrement'
import { Keybindings } from '@/components/editor/types'

const views: EditorView[] = []

// jsdom has no layout, so give CodeMirror's measuring something to read.
beforeAll(() => {
  Range.prototype.getClientRects = () =>
    [] as unknown as ReturnType<Range['getClientRects']>
  Range.prototype.getBoundingClientRect = () =>
    ({
      x: 0,
      y: 0,
      top: 0,
      left: 0,
      bottom: 0,
      right: 0,
      width: 0,
      height: 0,
    } as DOMRect)
})

afterEach(() => {
  views.forEach((view) => view.destroy())
  views.length = 0
})

async function editor(doc: string) {
  const view = new EditorView({
    state: EditorState.create({
      doc,
      extensions: [keybindingsCompartment(), basicSetup],
    }),
    parent: document.body,
  })
  views.push(view)

  view.dispatch({
    effects: reconfigureKeybindings(await loadKeybindings(Keybindings.VIM)),
  })

  return view
}

// Types each key into vim, e.g. type(view, 'V', 'G', 'g', '<C-a>'). jsdom has
// no layout, so j and k (which move by screen lines) can't be used here.
function type(view: EditorView, ...keys: string[]) {
  const cm = getCM(view)!
  keys.forEach((key) => Vim.handleKey(cm, key, 'user'))
}

const text = (view: EditorView) => view.state.doc.toString()
const cursor = (view: EditorView) => getCM(view)!.getCursor()
const visualMode = (view: EditorView) => getCM(view)!.state.vim!.visualMode

describe('{Visual}g CTRL-A', () => {
  test('numbers a list progressively', async () => {
    const view = await editor('0.\n0.\n0.\n0.')

    type(view, 'V', 'G', 'g', '<C-a>')

    expect(text(view)).toBe('1.\n2.\n3.\n4.')
    expect(visualMode(view)).toBe(false)
    expect(cursor(view)).toMatchObject({ line: 0, ch: 0 })
  })

  test('steps by the count', async () => {
    const view = await editor('0\n0\n0')

    type(view, 'V', 'G', '2', 'g', '<C-a>')

    expect(text(view)).toBe('2\n4\n6')
  })

  test('skips lines without a number', async () => {
    const view = await editor('1\nx\n1')

    type(view, 'V', 'G', 'g', '<C-a>')

    expect(text(view)).toBe('2\nx\n3')
  })

  test('repeats with .', async () => {
    const view = await editor('0.\n0.\n0.\n0.')

    type(view, 'V', 'G', 'g', '<C-a>', '.')

    expect(text(view)).toBe('2.\n4.\n6.\n8.')
  })

  test('takes Ctrl+A from the browser', async () => {
    const view = await editor('0.\n0.')
    type(view, 'V', 'G', 'g')

    const event = new KeyboardEvent('keydown', {
      key: 'a',
      keyCode: 65,
      ctrlKey: true,
      bubbles: true,
      cancelable: true,
    })
    view.contentDOM.dispatchEvent(event)

    expect(event.defaultPrevented).toBe(true)
    expect(text(view)).toBe('1.\n2.')
  })

  test('g CTRL-X counts down', async () => {
    const view = await editor('10\n10\n10')

    type(view, 'V', 'G', 'g', '<C-x>')

    expect(text(view)).toBe('9\n8\n7')
  })
})

describe('{Visual}CTRL-A', () => {
  test('adds the count to every highlighted line', async () => {
    const view = await editor('1\n5\n9\n1')

    type(view, 'V', '3', 'G', '3', '<C-a>')

    expect(text(view)).toBe('4\n8\n12\n1')
  })

  test('CTRL-X subtracts', async () => {
    const view = await editor('1\n5')

    type(view, 'V', 'G', '<C-x>')

    expect(text(view)).toBe('0\n4')
  })

  test('changes only the first number on each line', async () => {
    const view = await editor('a 1 2\nb 3 4')

    type(view, 'V', 'G', '<C-a>')

    expect(text(view)).toBe('a 2 2\nb 4 4')
  })

  test('changes only numbers inside a characterwise selection', async () => {
    const view = await editor('1 2 3')

    type(view, 'w', 'v', 'l', '<C-a>')

    expect(text(view)).toBe('1 3 3')
    expect(cursor(view)).toMatchObject({ line: 0, ch: 2 })
  })

  test('changes only numbers inside a block selection', async () => {
    const view = await editor('1 1\n1 1')

    type(view, 'w', '<C-v>', 'G', 'w', '<C-a>')

    expect(text(view)).toBe('1 2\n1 2')
  })

  test('is undone in one step', async () => {
    const view = await editor('0\n0\n0')

    type(view, 'V', 'G', 'g', '<C-a>', 'u')

    expect(text(view)).toBe('0\n0\n0')
  })

  test('leaves normal-mode CTRL-A working', async () => {
    const view = await editor('x 7')

    type(view, '<C-a>')

    expect(text(view)).toBe('x 8')
  })
})

describe('incrementFirstNumber', () => {
  test.each([
    ['7', 1, '8'],
    ['-1', 2, '1'],
    ['0', -1, '-1'],
    ['0x0f', 1, '0x10'],
    ['0b011', 1, '0b100'],
    ['007', 1, '010'],
  ])('%s + %d gives %s', (input, amount, output) => {
    expect(incrementFirstNumber(input, amount)?.replacement).toBe(output)
  })

  test('finds nothing without a number', () => {
    expect(incrementFirstNumber('abc', 1)).toBeNull()
  })
})
