import React from 'react'
import { render, screen } from '@testing-library/react'
import CodeMirrorEditor from '@/components/forum/composer/CodeMirrorEditor'

jest.mock('@/utils/forum/api', () => ({
  autocompleteUsers: jest.fn(),
  uploadImage: jest.fn(),
  UploadRejectedError: class extends Error {},
}))

jest.mock('@/hooks/forum/use-forum-tracks', () => ({
  useForumTracks: () => [],
}))

describe('CodeMirrorEditor spellcheck', () => {
  test('turns on the browser spellcheck for the text', () => {
    render(
      <CodeMirrorEditor
        value="hello"
        onChange={jest.fn()}
        onSubmit={jest.fn()}
        preview={null}
      />
    )

    expect(screen.getByLabelText('Post content (markdown)')).toHaveAttribute(
      'spellcheck',
      'true'
    )
  })

  test('turns spellcheck off inside code', () => {
    render(
      <CodeMirrorEditor
        value={'wrold `cdoe`\n\n```\nfoo\n```'}
        onChange={jest.fn()}
        onSubmit={jest.fn()}
        preview={null}
      />
    )

    // CodeMirror gives the editor no role or text to query, so this reads
    // the DOM directly.
    /* eslint-disable testing-library/no-node-access */
    const off = [
      ...screen
        .getByLabelText('Post content (markdown)')
        .querySelectorAll('[spellcheck="false"]'),
    ].map((el) => el.textContent)
    /* eslint-enable testing-library/no-node-access */
    // CodeMirror draws a code block as one span for each line.
    expect(off).toEqual(['`cdoe`', '```', 'foo', '```'])
  })
})
