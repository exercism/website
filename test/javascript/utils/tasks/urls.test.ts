import { NO_FILTERS, tasksPath } from '@/utils/tasks/urls'

describe('tasksPath', () => {
  test('is the page with no filters', () => {
    expect(tasksPath(NO_FILTERS)).toBe('/contributing/tasks')
  })

  test('puts every filter and the page in the query string', () => {
    expect(
      tasksPath(
        {
          mine: 'waiting_on',
          waitingOn: 'alice',
          person: 'bob',
          repo: 'exercism/ruby',
          track: 'ruby',
        },
        3
      )
    ).toBe(
      '/contributing/tasks?mine=waiting_on&waiting_on=alice&person=bob&repo=exercism%2Fruby&track=ruby&page=3'
    )
  })

  test('leaves out the first page', () => {
    expect(tasksPath({ ...NO_FILTERS, repo: 'exercism/ruby' }, 1)).toBe(
      '/contributing/tasks?repo=exercism%2Fruby'
    )
  })
})
