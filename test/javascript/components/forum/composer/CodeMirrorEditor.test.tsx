import React from 'react'
import { render, screen } from '@testing-library/react'
import CodeMirrorEditor from '@/components/forum/composer/CodeMirrorEditor'

jest.mock('@/utils/forum/api', () => ({
  autocompleteUsers: jest.fn(),
  uploadImage: jest.fn(),
  UploadRejectedError: class extends Error {},
}))

describe('CodeMirrorEditor spellcheck', () => {
  test('turns on the browser spellcheck for the text', () => {
    render(
      <CodeMirrorEditor
        value="hello"
        onChange={jest.fn()}
        onSubmit={jest.fn()}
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
      />
    )

    expect(screen.getByText('`cdoe`')).toHaveAttribute('spellcheck', 'false')
  })
})
