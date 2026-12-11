import { createPost, likePost, saveDraftOnLeave } from '@/utils/forum/api'
import { LoggedOutError } from '@/utils/forum/errors'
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

  it('sends snake_case keys for a draft saved as the page closes', async () => {
    const mockFetch = jest.fn().mockResolvedValue({})
    const original = global.fetch
    global.fetch = mockFetch

    await saveDraftOnLeave('new-thread', { contentMarkdown: 'Hello' })

    global.fetch = original
    expect(JSON.parse(mockFetch.mock.calls[0][1].body)).toEqual({
      content_markdown: 'Hello',
    })
  })

  it('says why a write was refused', async () => {
    class FakeResponse {
      constructor(public status: number) {}
    }
    const original = global.Response
    global.Response = FakeResponse as unknown as typeof Response
    const refuse = (status: number) =>
      mockSendRequest.mockReturnValue({
        fetch: Promise.reject(new FakeResponse(status)),
      })

    refuse(401)
    await expect(likePost(1)).rejects.toBeInstanceOf(LoggedOutError)
    refuse(429)
    await expect(likePost(1)).rejects.toThrow("You've gone too fast")

    global.Response = original
  })

  it("shows the server's message when a post fails validation", async () => {
    class FakeResponse {
      constructor(public status: number, private body: unknown) {}
      clone() {
        return this
      }
      async json() {
        return this.body
      }
    }
    const original = global.Response
    global.Response = FakeResponse as unknown as typeof Response
    mockSendRequest.mockReturnValue({
      fetch: Promise.reject(
        new FakeResponse(400, {
          error: {
            type: 'failed_validations',
            message: 'Something went wrong',
            full_messages: ['Your post is too long'],
          },
        })
      ),
    })

    await expect(createPost(3, 'Hello', null)).rejects.toThrow(
      'Your post is too long'
    )

    global.Response = original
  })
})
