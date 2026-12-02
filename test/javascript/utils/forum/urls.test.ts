import {
  categoryPath,
  replyPath,
  searchPath,
  tagPath,
  threadPath,
  withPage,
} from '@/utils/forum/urls'

describe('forum URLs', () => {
  const thread = { slug: 'hello-world', id: 12 }

  it('builds thread URLs, leaving out post 1', () => {
    expect(threadPath(thread)).toBe('/forum/t/hello-world/12')
    expect(threadPath(thread, 1)).toBe('/forum/t/hello-world/12')
    expect(threadPath(thread, 5)).toBe('/forum/t/hello-world/12/5')
  })

  it('builds reply URLs', () => {
    expect(replyPath(thread)).toBe('/forum/t/hello-world/12/reply')
    expect(replyPath(thread, 3)).toBe('/forum/t/hello-world/12/reply?to=3')
  })

  it("uses the category's path, which includes its parent", () => {
    expect(categoryPath({ path: 'programming/ruby' })).toBe(
      '/forum/c/programming/ruby'
    )
  })

  it('encodes tags and search queries', () => {
    expect(tagPath('c#')).toBe('/forum/tag/c%23')
    expect(searchPath({ q: 'a b', resolved: true })).toBe(
      '/forum/search?q=a+b&resolved=1'
    )
  })

  it('adds the page, leaving out page 1', () => {
    expect(withPage('/forum', 1)).toBe('/forum')
    expect(withPage('/forum', 2)).toBe('/forum?page=2')
    expect(withPage('/forum?order=top', 3)).toBe('/forum?order=top&page=3')
  })
})
