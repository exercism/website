import React from 'react'
import { fireEvent, render, screen, waitFor } from '@testing-library/react'
import { router } from '@inertiajs/react'
import { CategoryWatchToggle } from '@/components/forum/threads/CategoryWatchToggle'
import type { ForumCategory } from '@/components/forum/types'
import { withCategoryWatchChanged } from '@/hooks/forum/use-watch-category'
import { useViewer } from '@/hooks/forum/use-viewer'
import { unwatchCategory, watchCategory } from '@/utils/forum/api'
import { goToSignIn } from '@/utils/forum/sign-in'

jest.mock('@inertiajs/react', () => ({ router: { replace: jest.fn() } }))
jest.mock('@/hooks/forum/use-viewer', () => ({ useViewer: jest.fn() }))
jest.mock('@/utils/forum/api', () => ({
  watchCategory: jest.fn(),
  unwatchCategory: jest.fn(),
}))
jest.mock('@/utils/forum/sign-in', () => ({ goToSignIn: jest.fn() }))
jest.mock('react-hot-toast', () => ({ error: jest.fn(), success: jest.fn() }))

function category(
  id: string,
  name: string,
  parentId: string | null = null
): ForumCategory {
  return {
    id,
    slug: name.toLowerCase(),
    path: name.toLowerCase(),
    name,
    description: null,
    parentId,
    threadsCount: 0,
    audience: 'everyone',
    isModeratorsOnlyThreads: false,
    isTrackSpecific: false,
    isLocaleSpecific: false,
  }
}

const building = category('building', 'Building')
const website = category('building_website', 'Website', 'building')

describe('CategoryWatchToggle', () => {
  beforeEach(() => jest.clearAllMocks())

  it('watches the category with the API and updates the page', async () => {
    ;(useViewer as jest.Mock).mockReturnValue({ handle: 'iHiD' })
    ;(watchCategory as jest.Mock).mockResolvedValue(true)
    render(
      <CategoryWatchToggle
        category={building}
        parent={null}
        viewerState={{ isWatching: false, isWatchingParent: false }}
      />
    )

    const toggle = screen.getByRole('button', { name: 'Watch this category' })
    expect(toggle).toHaveAttribute('aria-pressed', 'false')
    fireEvent.click(toggle)

    await waitFor(() => expect(router.replace).toHaveBeenCalled())
    expect(watchCategory).toHaveBeenCalledWith('building')
  })

  it('calls an area an area', () => {
    ;(useViewer as jest.Mock).mockReturnValue({ handle: 'iHiD' })
    render(
      <CategoryWatchToggle
        category={website}
        parent={building}
        viewerState={{ isWatching: true, isWatchingParent: false }}
      />
    )

    expect(
      screen.getByRole('button', { name: 'Watch this area' })
    ).toHaveAttribute('aria-pressed', 'true')
  })

  it('says an area is covered when its parent is watched', () => {
    ;(useViewer as jest.Mock).mockReturnValue({ handle: 'iHiD' })
    render(
      <CategoryWatchToggle
        category={website}
        parent={building}
        viewerState={{ isWatching: false, isWatchingParent: true }}
      />
    )

    const toggle = screen.getByRole('button', { name: 'Watch this area' })
    expect(toggle).toHaveAttribute('aria-pressed', 'true')
    expect(toggle).toHaveAttribute('aria-disabled', 'true')
    fireEvent.click(toggle)
    expect(watchCategory).not.toHaveBeenCalled()
    expect(unwatchCategory).not.toHaveBeenCalled()
  })

  it('sends a signed-out visitor to sign in', () => {
    ;(useViewer as jest.Mock).mockReturnValue(null)
    render(
      <CategoryWatchToggle
        category={building}
        parent={null}
        viewerState={null}
      />
    )

    fireEvent.click(screen.getByRole('button', { name: 'Watch this category' }))

    expect(goToSignIn).toHaveBeenCalled()
    expect(watchCategory).not.toHaveBeenCalled()
  })
})

describe('withCategoryWatchChanged', () => {
  const props = {
    category: building,
    categoryViewerState: { isWatching: false, isWatchingParent: false },
  }

  it('sets isWatching on the same category', () => {
    expect(withCategoryWatchChanged(props, 'building', true)).toEqual({
      ...props,
      categoryViewerState: { isWatching: true, isWatchingParent: false },
    })
  })

  it('leaves another category alone', () => {
    expect(withCategoryWatchChanged(props, 'off_topic', true)).toBe(props)
  })
})
