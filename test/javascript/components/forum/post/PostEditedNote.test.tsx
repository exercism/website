import React from 'react'
import { fireEvent, render, screen } from '@testing-library/react'
import { PostEditedNote } from '@/components/forum/post/PostEditedNote'
import type { ForumPost } from '@/components/forum/types'
import { useViewer } from '@/hooks/forum/use-viewer'
import { goToSignIn } from '@/utils/forum/sign-in'

jest.mock('@/hooks/forum/use-viewer', () => ({ useViewer: jest.fn() }))
jest.mock('@/utils/forum/sign-in', () => ({ goToSignIn: jest.fn() }))
jest.mock('@/components/forum/post/PostRevisionsModal', () => ({
  PostRevisionsModal: () => <p>History</p>,
}))

const mockUseViewer = useViewer as jest.MockedFunction<typeof useViewer>
const post = {
  id: 9,
  number: 6,
  edited_at: '2026-11-01T00:00:00Z',
  revisions_count: 1,
} as ForumPost

describe('PostEditedNote', () => {
  beforeEach(() => jest.clearAllMocks())

  // The revisions endpoint needs a session.
  it('sends a signed-out visitor to sign in, without opening the history', () => {
    mockUseViewer.mockReturnValue(null)
    render(<PostEditedNote post={post} />)

    fireEvent.click(screen.getByRole('button', { name: /Edited/ }))

    expect(goToSignIn).toHaveBeenCalled()
    expect(screen.queryByText('History')).not.toBeInTheDocument()
  })

  it('opens the history for a signed-in user', () => {
    mockUseViewer.mockReturnValue({ handle: 'iHiD', is_onboarded: true })
    render(<PostEditedNote post={post} />)

    fireEvent.click(screen.getByRole('button', { name: /Edited/ }))

    expect(screen.getByText('History')).toBeInTheDocument()
    expect(goToSignIn).not.toHaveBeenCalled()
  })
})
