import React from 'react'
import { fireEvent, render, screen, waitFor } from '@testing-library/react'
import { router } from '@inertiajs/react'
import toast from 'react-hot-toast'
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
jest.mock('@/utils/forum/report-error', () => ({ reportError: jest.fn() }))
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

const unfiltered = { track: null, exercise: null, locale: null }
const wholeBuilding = { categoryId: 'building', ...unfiltered }

describe('CategoryWatchToggle', () => {
  beforeEach(() => jest.clearAllMocks())

  it('watches the category with the API and updates the page', async () => {
    ;(useViewer as jest.Mock).mockReturnValue({ handle: 'iHiD' })
    ;(watchCategory as jest.Mock).mockResolvedValue(true)
    render(
      <CategoryWatchToggle
        name="Building"
        category={building}
        {...unfiltered}
        viewerState={{ isWatching: false, watchingWithin: null }}
      />
    )

    const toggle = screen.getByRole('button', { name: 'Watch “Building”' })
    expect(toggle).toHaveAttribute('aria-pressed', 'false')
    fireEvent.click(toggle)

    await waitFor(() => expect(router.replace).toHaveBeenCalled())
    expect(watchCategory).toHaveBeenCalledWith(wholeBuilding)
    expect(toast.success).toHaveBeenCalledWith('Watching “Building”')
  })

  it.each([
    [false, null, 'Watch “Building › Rust”'],
    [true, null, 'Unwatch “Building › Rust”'],
    [false, 'Building', "You're watching all of “Building”"],
  ])(
    'has a tooltip for isWatching %s within %s',
    async (isWatching, watchingWithin, tip) => {
      ;(useViewer as jest.Mock).mockReturnValue({ handle: 'iHiD' })
      render(
        <CategoryWatchToggle
          name="Building › Rust"
          category={building}
          {...unfiltered}
          track="rust"
          viewerState={{ isWatching, watchingWithin }}
        />
      )

      fireEvent.mouseEnter(
        screen.getByRole('button', { name: 'Watch “Building › Rust”' })
      )

      expect(await screen.findByRole('tooltip')).toHaveTextContent(tip)
    }
  )

  it('says in a toast that it stopped, once that is saved', async () => {
    ;(useViewer as jest.Mock).mockReturnValue({ handle: 'iHiD' })
    ;(unwatchCategory as jest.Mock).mockResolvedValue(false)
    render(
      <CategoryWatchToggle
        name="Building"
        category={building}
        {...unfiltered}
        viewerState={{ isWatching: true, watchingWithin: null }}
      />
    )

    fireEvent.click(screen.getByRole('button'))
    expect(toast.success).not.toHaveBeenCalled()

    await waitFor(() =>
      expect(toast.success).toHaveBeenCalledWith(
        'No longer watching “Building”'
      )
    )
    expect(toast.success).toHaveBeenCalledTimes(1)
  })

  it('shows only the error if the change is not saved', async () => {
    ;(useViewer as jest.Mock).mockReturnValue({ handle: 'iHiD' })
    ;(watchCategory as jest.Mock).mockRejectedValue(new Error('offline'))
    render(
      <CategoryWatchToggle
        name="Building"
        category={building}
        {...unfiltered}
        viewerState={{ isWatching: false, watchingWithin: null }}
      />
    )

    fireEvent.click(screen.getByRole('button'))

    await waitFor(() =>
      expect(toast.error).toHaveBeenCalledWith(
        "We couldn't change that. Please try again."
      )
    )
    expect(toast.success).not.toHaveBeenCalled()
  })

  it('names an area with its category', () => {
    ;(useViewer as jest.Mock).mockReturnValue({ handle: 'iHiD' })
    render(
      <CategoryWatchToggle
        name="Building › Website"
        category={website}
        {...unfiltered}
        viewerState={{ isWatching: true, watchingWithin: null }}
      />
    )

    expect(
      screen.getByRole('button', { name: 'Watch “Building › Website”' })
    ).toHaveAttribute('aria-pressed', 'true')
  })

  it('says an area is covered when its parent is watched', () => {
    ;(useViewer as jest.Mock).mockReturnValue({ handle: 'iHiD' })
    render(
      <CategoryWatchToggle
        name="Building › Website"
        category={website}
        {...unfiltered}
        viewerState={{ isWatching: false, watchingWithin: 'Building' }}
      />
    )

    const toggle = screen.getByRole('button', {
      name: 'Watch “Building › Website”',
    })
    expect(toggle).toHaveAttribute('aria-pressed', 'true')
    expect(toggle).toHaveAttribute('aria-disabled', 'true')
    fireEvent.click(toggle)
    expect(watchCategory).not.toHaveBeenCalled()
    expect(unwatchCategory).not.toHaveBeenCalled()
  })

  it('watches only the filtered list', async () => {
    ;(useViewer as jest.Mock).mockReturnValue({ handle: 'iHiD' })
    ;(watchCategory as jest.Mock).mockResolvedValue(true)
    render(
      <CategoryWatchToggle
        name="Building › Rust"
        category={building}
        {...unfiltered}
        track="rust"
        viewerState={{ isWatching: false, watchingWithin: null }}
      />
    )

    fireEvent.click(
      screen.getByRole('button', { name: 'Watch “Building › Rust”' })
    )

    await waitFor(() => expect(router.replace).toHaveBeenCalled())
    expect(watchCategory).toHaveBeenCalledWith({
      ...wholeBuilding,
      track: 'rust',
    })
  })

  it('locks a filtered list inside a watched one', () => {
    ;(useViewer as jest.Mock).mockReturnValue({ handle: 'iHiD' })
    render(
      <CategoryWatchToggle
        name="Building › Rust"
        category={building}
        {...unfiltered}
        track="rust"
        viewerState={{ isWatching: false, watchingWithin: 'Building' }}
      />
    )

    const toggle = screen.getByRole('button', {
      name: 'Watch “Building › Rust”',
    })
    expect(toggle).toHaveAttribute('aria-pressed', 'true')
    expect(toggle).toHaveAttribute('aria-disabled', 'true')
  })

  it('sends a signed-out visitor to sign in', () => {
    ;(useViewer as jest.Mock).mockReturnValue(null)
    render(
      <CategoryWatchToggle
        name="Building"
        category={building}
        {...unfiltered}
        viewerState={null}
      />
    )

    fireEvent.click(screen.getByRole('button', { name: 'Watch “Building”' }))

    expect(goToSignIn).toHaveBeenCalled()
    expect(watchCategory).not.toHaveBeenCalled()
  })
})

describe('withCategoryWatchChanged', () => {
  const props = {
    category: building,
    ...unfiltered,
    categoryViewerState: { isWatching: false, watchingWithin: null },
  }

  it('sets isWatching on the same category', () => {
    expect(withCategoryWatchChanged(props, wholeBuilding, true)).toEqual({
      ...props,
      categoryViewerState: { isWatching: true, watchingWithin: null },
    })
  })

  it('leaves another category, or another list in the category, alone', () => {
    for (const other of [{ categoryId: 'off_topic' }, { track: 'rust' }]) {
      const list = { ...wholeBuilding, ...other }
      expect(withCategoryWatchChanged(props, list, true)).toBe(props)
    }
  })
})
