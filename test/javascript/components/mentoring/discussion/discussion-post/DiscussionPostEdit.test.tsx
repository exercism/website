import React from 'react'
import { render } from '../../../../test-utils'
import { waitFor } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import { DiscussionPostEdit } from '../../../../../../app/javascript/components/mentoring/discussion/discussion-post/DiscussionPostEdit'
import { stubRange } from '../../../../support/code-mirror-helpers'
import { createDiscussionPost } from '../../../../factories/DiscussionPostFactory'

stubRange()

test('prefills form with previous value', async () => {
  render(
    <DiscussionPostEdit
      item={createDiscussionPost({ contentMarkdown: '# Hello' })}
      onUpdate={jest.fn()}
      onCancel={jest.fn()}
    />
  )

  await waitFor(() => {
    // eslint-disable-next-line testing-library/no-node-access -- the editor's value can only be read through the CodeMirror instance on its root element
    const wrapper = document.querySelector('.CodeMirror') as HTMLElement & {
      CodeMirror: { getValue: () => string }
    }
    const editor = wrapper.CodeMirror
    expect(editor.getValue()).toEqual('# Hello')
  })
})
// It's hard to assert on the text editor value
test.todo('closing form resets text to original value')
