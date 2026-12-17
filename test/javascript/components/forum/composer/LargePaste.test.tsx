import React, { useState } from 'react'
import { act, fireEvent, render, screen, within } from '@testing-library/react'
import CodeMirrorEditor from '@/components/forum/composer/CodeMirrorEditor'

jest.mock('@/utils/forum/api', () => ({
  autocompleteUsers: jest.fn(),
  uploadImage: jest.fn(),
  UploadRejectedError: class extends Error {},
}))

jest.mock('@/hooks/forum/use-forum-tracks', () => ({
  useForumTracks: () => [],
}))

const CODE = Array.from(
  { length: 12 },
  (_, i) => `puts "line ${i}" # it's`
).join('\n')

let latest = ''

function Editor({ initial = 'Intro' }: { initial?: string }) {
  const [value, setValue] = useState(initial)
  latest = value
  return (
    <CodeMirrorEditor
      value={value}
      onChange={setValue}
      onSubmit={jest.fn()}
      autoFocus
      preview={null}
    />
  )
}

function paste(text: string) {
  const content = screen.getByLabelText('Post content (markdown)')
  const event = new Event('paste', { bubbles: true, cancelable: true })
  Object.assign(event, {
    clipboardData: { files: [], getData: () => text },
  })
  act(() => {
    content.dispatchEvent(event)
  })
  return event
}

function choose(name: string) {
  fireEvent.click(
    within(screen.getByRole('dialog')).getByRole('button', { name })
  )
}

describe('pasting a large block of text', () => {
  it('asks how to paste it, and can put it in a code block', () => {
    render(<Editor />)
    const event = paste(CODE)

    expect(event.defaultPrevented).toBe(true)
    expect(screen.getByText('Paste this as code?')).toBeInTheDocument()
    expect(screen.getByText(/You're pasting 12 lines/)).toBeInTheDocument()

    choose('Code block')
    expect(latest).toBe(`Intro\n\`\`\`\n${CODE}\n\`\`\`\n`)
    expect(screen.queryByText('Paste this as code?')).not.toBeInTheDocument()
  })

  it('pastes nothing if the question is closed', () => {
    render(<Editor />)
    paste(CODE)
    fireEvent.keyDown(screen.getByRole('dialog'), {
      key: 'Escape',
      keyCode: 27,
    })
    expect(screen.queryByText('Paste this as code?')).not.toBeInTheDocument()
    expect(latest).toBe('Intro')
  })

  it('can put it in a code block inside a spoiler', () => {
    render(<Editor />)
    paste(CODE)
    choose('Code block in a spoiler')
    expect(latest).toBe(
      `Intro\n[spoiler]\n\`\`\`\n${CODE}\n\`\`\`\n[/spoiler]\n`
    )
  })

  it('can paste it as it is, quotes and all', () => {
    render(<Editor />)
    paste(CODE)
    choose('Paste as it is')
    expect(latest).toBe(`Intro${CODE}`)
  })

  it('focuses the "Code block" button when it opens', () => {
    render(<Editor />)
    paste(CODE)
    expect(
      within(screen.getByRole('dialog')).getByRole('button', {
        name: 'Code block',
      })
    ).toHaveFocus()
  })

  it('pastes nothing if the author clicks outside it', () => {
    render(<Editor />)
    paste(CODE)
    // The overlay has no role or label to find it by.
    // eslint-disable-next-line testing-library/no-node-access
    const overlay = screen.getByRole('dialog').parentElement as HTMLElement
    fireEvent.mouseDown(overlay)
    fireEvent.mouseUp(overlay)
    fireEvent.click(overlay)
    expect(screen.queryByText('Paste this as code?')).not.toBeInTheDocument()
    expect(latest).toBe('Intro')
  })

  it('pastes straight in, with no question, inside a code block', () => {
    render(<Editor initial={'```\nputs 1'} />)
    paste(CODE)
    expect(screen.queryByRole('dialog')).not.toBeInTheDocument()
    expect(latest).toContain(CODE)
  })

  it("doesn't ask about a short paste", () => {
    render(<Editor />)
    paste('one\ntwo')
    expect(screen.queryByText('Paste this as code?')).not.toBeInTheDocument()
    expect(latest).toBe('Introone\ntwo')
  })
})
