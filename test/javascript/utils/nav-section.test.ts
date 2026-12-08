import { initNavSection, sectionFor } from '@/utils/nav-section'

describe('sectionFor', () => {
  it.each([
    ['/tracks/ruby/exercises', 'learn'],
    ['/forum/t/a-thread/1', 'discover'],
    ['/hu/docs', 'contribute'],
    ['/about', 'more'],
    ['/insiders', 'insiders'],
    ['/', null],
    ['/settings', null],
    ['/forums', null],
  ])('%s is in %s', (path, section) => {
    expect(sectionFor(path)).toBe(section)
  })
})

describe('initNavSection', () => {
  it('marks the section, and moves the mark when Turbo changes the page', () => {
    document.body.innerHTML = `<header id="site-header">
      <li data-section="learn"></li><li data-section="discover"></li>
    </header>`
    const marked = () =>
      document.querySelector<HTMLElement>('.current')?.dataset.section

    window.history.pushState({}, '', '/forum')
    initNavSection()
    expect(marked()).toBe('discover')

    window.history.pushState({}, '', '/tracks')
    document.dispatchEvent(new Event('turbo:load'))
    expect(marked()).toBe('learn')
    expect(document.querySelectorAll('.current')).toHaveLength(1)
  })
})
