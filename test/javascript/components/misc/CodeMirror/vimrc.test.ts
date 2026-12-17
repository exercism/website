import { EditorState } from '@codemirror/state'
import { EditorView } from '@codemirror/view'
import { basicSetup } from 'codemirror'
import { Vim, getCM } from '@replit/codemirror-vim'
import {
  keybindingsCompartment,
  loadKeybindings,
  reconfigureKeybindings,
} from '@/components/misc/CodeMirror/keybindingsCompartment'
import {
  applyVimrc,
  normalizeKeys,
  parseVimrc,
} from '@/components/misc/CodeMirror/vimrc'
import { Keybindings } from '@/components/editor/types'

const views: EditorView[] = []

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
  applyVimrc(Vim, '')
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

function type(view: EditorView, ...keys: string[]) {
  const cm = getCM(view)!
  keys.forEach((key) => Vim.handleKey(cm, key, 'user'))
}

const text = (view: EditorView) => view.state.doc.toString()

describe('parseVimrc', () => {
  test('reads mapping commands and skips everything else', () => {
    const { commands, skipped } = parseVimrc(
      [
        '" page like pine',
        'map <Space> <C-F>',
        'nnoremap -       <C-B>',
        '',
        'set number',
        'map x',
        'iunmap jj',
      ].join('\n')
    )

    expect(commands).toEqual([
      {
        type: 'map',
        lhs: '<Space>',
        rhs: '<C-f>',
        context: undefined,
        noremap: false,
      },
      {
        type: 'map',
        lhs: '-',
        rhs: '<C-b>',
        context: 'normal',
        noremap: true,
      },
      { type: 'unmap', lhs: 'jj', context: 'insert' },
    ])
    expect(skipped).toEqual([
      { number: 5, text: 'set number' },
      { number: 6, text: 'map x' },
    ])
  })
})

describe('normalizeKeys', () => {
  test('writes key names the way the vim package does', () => {
    expect(normalizeKeys('<space><C-F><c-w>j<CR><esc><Leader>')).toBe(
      '<Space><C-f><C-w>j<CR><Esc><Leader>'
    )
  })
})

describe('applyVimrc', () => {
  test('maps keys in normal mode', async () => {
    const view = await editor('1')

    applyVimrc(Vim, 'map <Space> <C-A>')
    type(view, '<Space>')

    expect(text(view)).toBe('2')
  })

  test('leaves insert mode alone', async () => {
    const view = await editor('1')

    applyVimrc(Vim, 'map - <C-A>')
    type(view, 'i')

    expect(Vim.handleKey(getCM(view)!, '-', 'user')).toBeFalsy()
    expect(text(view)).toBe('1')
  })

  test('removes the previous mappings when the vimrc changes', async () => {
    const view = await editor('1')

    applyVimrc(Vim, 'nmap <Space> <C-A>')
    applyVimrc(Vim, 'nmap - <C-A>')
    type(view, '<Space>', '-')

    expect(text(view)).toBe('2')
  })
})
