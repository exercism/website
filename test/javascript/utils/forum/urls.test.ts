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
    expect(categoryPath({ path: 'support/translation' })).toBe(
      '/forum/support/translation'
    )
  })

  it('encodes the search text, filters included', () => {
    expect(searchPath({ q: 'a b' })).toBe('/forum/search?q=a+b')
    expect(searchPath({ q: 'bob track:c# after:2026-12-01' })).toBe(
      '/forum/search?q=bob+track%3Ac%23+after%3A2026-12-01'
    )
    expect(searchPath({ q: '' })).toBe('/forum/search')
    expect(searchPath()).toBe('/forum/search')
  })

  it('builds the new thread URL with what the composer starts with', () => {
    expect(newThreadPath()).toBe('/forum/new')
    expect(newThreadPath({ categoryId: 'off_topic' })).toBe(
      '/forum/new?category=off_topic'
    )
    expect(newThreadPath({ trackSlug: 'ruby', exerciseSlug: 'bob' })).toBe(
      '/forum/new?track=ruby&exercise=bob'
    )
  })

  it('builds list URLs, leaving out what is not set', () => {
    const category = {
      path: 'support/translation',
      isTrackSpecific: true,
    }
    expect(threadListPath()).toBe('/forum')
    expect(threadListPath({ category })).toBe('/forum/support/translation')
    expect(
      threadListPath({
        category,
        track: 'ruby',
        mine: ['started', 'watching'],
        order: 'top',
        page: 2,
      })
    ).toBe(
      '/forum/support/translation/ruby?mine=started,watching&order=top&page=2'
    )
    expect(
      threadListPath({ order: 'latest', mine: [], filter: 'unread' })
    ).toBe('/forum?filter=unread')
  })

  it('puts the track and exercise in the path', () => {
    const category = { path: 'programming', isTrackSpecific: true }
    expect(threadListPath({ category, track: 'ruby', exercise: 'bob' })).toBe(
      '/forum/programming/ruby/bob'
    )
    expect(threadListPath({ category, track: 'general' })).toBe(
      '/forum/programming/general'
    )
    // General threads are about no track, so they have no exercise.
    expect(
      threadListPath({ category, track: 'general', exercise: 'bob' })
    ).toBe('/forum/programming/general')
    expect(threadListPath({ category, exercise: 'bob' })).toBe(
      '/forum/programming'
    )
  })

  it('leaves out the track for a category not about tracks', () => {
    expect(
      threadListPath({
        category: { path: 'off-topic', isTrackSpecific: false },
        track: 'ruby',
      })
    ).toBe('/forum/off-topic')
    expect(threadListPath({ track: 'ruby' })).toBe('/forum')
  })

  it('puts the language in the path for a category about languages', () => {
    const translation = {
      path: 'support/translation',
      isTrackSpecific: false,
      isLocaleSpecific: true,
    }
    expect(threadListPath({ category: translation, locale: 'pt-BR' })).toBe(
      '/forum/support/translation/pt-BR'
    )
    expect(
      threadListPath({
        category: { path: 'off-topic', isTrackSpecific: false },
        locale: 'pt-BR',
      })
    ).toBe('/forum/off-topic')
  })

  it('adds the page, leaving out page 1', () => {
    expect(withPage('/forum', 1)).toBe('/forum')
    expect(withPage('/forum', 2)).toBe('/forum?page=2')
    expect(withPage('/forum?order=top', 3)).toBe('/forum?order=top&page=3')
  })
})

describe('threadListTabPath', () => {
  const current = {
    category: { path: 'programming' },
    mine: ['watching' as const],
  }

  it('leaves a personal list for a sort, keeping the other choices', () => {
    // From Unread, Latest and Top must change the list.
    expect(threadListTabPath('latest', current)).toBe(
      '/forum/programming?mine=watching'
    )
    expect(threadListTabPath('top', current)).toBe(
      '/forum/programming?mine=watching&order=top'
    )
  })

  it('goes to a personal list', () => {
    expect(threadListTabPath('unread', current)).toBe(
      '/forum/programming?mine=watching&filter=unread'
    )
  })

  describe('on a page with a locale prefix', () => {
    beforeEach(() =>
      window.history.replaceState(null, '', '/de/forum/programming')
    )
    afterEach(() => window.history.replaceState(null, '', '/'))

    it('keeps the prefix', () => {
      const thread = { slug: 'hello-world', id: 12 }
      expect(threadPath(thread, 5)).toBe('/de/forum/t/hello-world/12/5')
      expect(replyPath(thread)).toBe('/de/forum/t/hello-world/12/reply')
      expect(categoryPath({ path: 'programming' })).toBe(
        '/de/forum/programming'
      )
      expect(threadListPath()).toBe('/de/forum')
      expect(searchPath({ q: 'loop' })).toBe('/de/forum/search?q=loop')
      expect(newThreadPath()).toBe('/de/forum/new')
    })
  })
})
