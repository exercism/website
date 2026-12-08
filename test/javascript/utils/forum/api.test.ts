import { createPost } from '@/utils/forum/api'
import { sendRequest } from '@/utils/send-request'

jest.mock('@/utils/send-request')

const mockSendRequest = sendRequest as jest.Mock

describe('the forum API', () => {
  it('sends snake_case keys', async () => {
    mockSendRequest.mockReturnValue({ fetch: Promise.resolve({}) })

    await createPost(3, 'Hello', 12)

    expect(JSON.parse(mockSendRequest.mock.calls[0][0].body)).toEqual({
      content_markdown: 'Hello',
      reply_to_post_id: 12,
    })
  })

  it('returns camelCase keys, as the page props have them', async () => {
    // sendRequest has already camelized the response with humps.
    mockSendRequest.mockReturnValue({
      fetch: Promise.resolve({
        post: { contentHtml: '<p>Hi</p>', isResolution: false },
        viewerState: { editablePostIds: [1] },
      }),
    })

    const result = await createPost(3, 'Hi', null)

    expect(result).toEqual({
      post: { contentHtml: '<p>Hi</p>', isResolution: false },
      viewerState: { editablePostIds: [1] },
    })
  })
})
