import React from 'react'
import { render } from '@testing-library/react'
import { router } from '@inertiajs/react'
import New from '@/pages/Forum/Threads/New'
import type { ForumCategory, ThreadsNewProps } from '@/components/forum/types'
import { useNewThreadModal } from '@/hooks/forum/use-new-thread-modal'

jest.mock('@inertiajs/react', () => ({ router: { visit: jest.fn() } }))
jest.mock('@/inertia/PageHead', () => ({ PageHead: () => null }))
jest.mock('@/components/forum/layout/ForumLayout', () => ({
  ForumLayout: jest.fn(),
}))

it('goes to the category and opens the modal with what the page loaded', () => {
  const website = {
    id: 'building_website',
    path: 'building/website',
  } as ForumCategory
  const categories = [
    { id: 'building', path: 'building', subcategories: [website] },
  ]
  const props = {
    categories,
    tracks: [],
    draft: null,
    initialCategoryId: 'building_website',
    initialTrackSlug: 'ruby',
    initialExerciseSlug: null,
  } as unknown as ThreadsNewProps
  render(<New {...props} />)

  const [path, options] = (router.visit as jest.Mock).mock.calls[0]
  expect(path).toBe('/forum/building/website')
  expect(options.replace).toBe(true)
  expect(useNewThreadModal.getState().isOpen).toBe(false)

  options.onSuccess()
  expect(useNewThreadModal.getState()).toMatchObject({
    isOpen: true,
    defaults: { categoryId: 'building_website', trackSlug: 'ruby' },
    newThread: { categories, tracks: [], draft: null },
  })
})
