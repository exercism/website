import {
  categoryPath,
  replyPath,
  searchPath,
  newThreadPath,
  threadListPath,
  threadListTabPath,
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

  it('encodes search queries', () => {
    expect(searchPath({ q: 'a b', resolved: true })).toBe(
      '/forum/search?q=a+b&resolved=1'
    )
    expect(searchPath({ q: 'bob', track: 'c#' })).toBe(
      '/forum/search?q=bob&track=c%23'
    )
  })

  it('puts the search dates in the URL', () => {
    expect(
      searchPath({ q: 'bob', after: '2026-12-01', before: '2026-12-05' })
    ).toBe('/forum/search?q=bob&after=2026-12-01&before=2026-12-05')
    expect(searchPath({ q: 'bob', after: '', before: null })).toBe(
      '/forum/search?q=bob'
    )
  })

  it('builds the new thread URL with what the composer starts with', () => {
    expect(newThreadPath()).toBe('/forum/new')
    expect(newThreadPath({ categoryId: 3 })).toBe('/forum/new?category=3')
    expect(newThreadPath({ trackSlug: 'ruby', exerciseSlug: 'bob' })).toBe(
      '/forum/new?track=ruby&exercise=bob'
    )
  })

  it('builds list URLs, leaving out what is not set', () => {
    const category = { path: 'building-exercism/website' }
    expect(threadListPath()).toBe('/forum')
    expect(threadListPath({ category })).toBe(
      '/forum/c/building-exercism/website'
    )
    expect(
      threadListPath({
        category,
        track: 'ruby',
        mine: ['started', 'watching'],
        order: 'top',
        page: 2,
      })
    ).toBe(
      '/forum/c/building-exercism/website?track=ruby&mine=started,watching&order=top&page=2'
    )
    expect(
      threadListPath({ order: 'latest', mine: [], filter: 'unread' })
    ).toBe('/forum?filter=unread')
  })

  it('adds the page, leaving out page 1', () => {
    expect(withPage('/forum', 1)).toBe('/forum')
    expect(withPage('/forum', 2)).toBe('/forum?page=2')
    expect(withPage('/forum?order=top', 3)).toBe('/forum?order=top&page=3')
  })
})

describe('threadListTabPath', () => {
  const current = {
    category: { path: 'using-exercism' },
    mine: ['watching' as const],
  }

  it('leaves a personal list for a sort, keeping the other choices', () => {
    // From Unread, Latest and Top must change the list.
    expect(threadListTabPath('latest', current)).toBe(
      '/forum/c/using-exercism?mine=watching'
    )
    expect(threadListTabPath('top', current)).toBe(
      '/forum/c/using-exercism?mine=watching&order=top'
    )
  })

  it('goes to a personal list', () => {
    expect(threadListTabPath('unread', current)).toBe(
      '/forum/c/using-exercism?mine=watching&filter=unread'
    )
  })
})
