import React from 'react'
import {
  fireEvent,
  render,
  screen,
  waitFor,
  within,
} from '@testing-library/react'
import { Composer } from '@/components/forum/composer/Composer'
import type {
  ForumCategory,
  ForumDraft,
  ForumUser,
} from '@/components/forum/types'
import { createPost, createThread, updatePost } from '@/utils/forum/api'
import { LoggedOutError } from '@/utils/forum/errors'

jest.mock('@inertiajs/react', () => ({ router: { visit: jest.fn() } }))
jest.mock('@/components/forum/composer/MarkdownEditor', () => ({
  MarkdownEditor: ({
    value,
    onChange,
  }: {
    value: string
    onChange: (value: string) => void
  }) => (
    <textarea
      aria-label="Content"
      value={value}
      onChange={(event) => onChange(event.target.value)}
    />
  ),
}))
jest.mock('@/components/forum/composer/MarkdownPreview', () => ({
  MarkdownPreview: () => null,
}))
const mockDiscard = jest.fn()
jest.mock('@/hooks/forum/use-draft', () => ({
  useDraft: () => ({
    status: 'idle',
    update: jest.fn(),
    hold: jest.fn(),
    release: jest.fn(),
    discard: mockDiscard,
  }),
}))
jest.mock('@/hooks/forum/thread-page-updates', () => ({
  useThreadPageUpdates: () => ({ postAdded: jest.fn() }),
}))
jest.mock('@/hooks/forum/use-forum-tracks', () => ({
  useForumTracks: () => mockTracks,
}))
jest.mock('@/hooks/forum/use-track-exercises', () => ({
  useTrackExercises: (slug: string | null) =>
    slug === 'python'
      ? [
          { slug: 'bob', title: 'Bob' },
          { slug: 'sieve', title: 'Sieve' },
        ]
      : null,
}))
jest.mock('@/utils/forum/report-error', () => ({ reportError: jest.fn() }))
jest.mock('@/utils/forum/api', () => ({
  ...jest.requireActual('@/utils/forum/api'),
  createPost: jest.fn(),
  createThread: jest.fn(),
  updatePost: jest.fn(),
}))

const category = (id: string, name: string): ForumCategory => ({
  id,
  slug: name.toLowerCase(),
  path: name.toLowerCase(),
  name,
  description: null,
  parentId: null,
  threadsCount: 0,
  audience: 'everyone',
  isModeratorsOnlyThreads: false,
  isTrackSpecific: true,
  isLocaleSpecific: false,
})

const mockTracks = [
  {
    slug: 'python',
    title: 'Python',
    iconUrl: 'https://example.test/python.svg',
  },
  { slug: 'ruby', title: 'Ruby', iconUrl: 'https://example.test/ruby.svg' },
]

function trackPicker() {
  return screen.getByRole('group', { name: 'Track (optional)' })
}

function chooseTrack(name: RegExp) {
  fireEvent.click(within(trackPicker()).getByRole('button'))
  fireEvent.click(within(trackPicker()).getByRole('radio', { name }))
}

function exercisePicker() {
  return screen.getByRole('group', { name: 'Exercise (optional)' })
}

function renderComposer(
  extra: Partial<{
    initialTrackSlug: string | null
    initialExerciseSlug: string | null
  }> = {},
  draft: ForumDraft | null = null
) {
  return render(
    <Composer
      target={{
        kind: 'new-thread',
        categories: [category('using', 'Using')],
        initialCategoryId: 'using',
        ...extra,
      }}
      draft={draft}
      onClose={jest.fn()}
    />
  )
}

describe('Composer track and exercise', () => {
  beforeEach(() => jest.clearAllMocks())

  it('starts with the track and exercise from the link', () => {
    renderComposer({ initialTrackSlug: 'python', initialExerciseSlug: 'bob' })

    expect(trackPicker()).toHaveTextContent('Python')
    expect(exercisePicker()).toHaveTextContent('Bob')
  })

  it('starts with the link’s track when the draft is empty', () => {
    renderComposer(
      { initialTrackSlug: 'python', initialExerciseSlug: 'bob' },
      { title: ' ', categoryId: null, contentMarkdown: '' }
    )

    expect(trackPicker()).toHaveTextContent('Python')
    expect(exercisePicker()).toHaveTextContent('Bob')
  })

  it('starts with the draft’s choices when it has any', () => {
    renderComposer(
      { initialTrackSlug: 'python' },
      { title: '', categoryId: 'using', trackSlug: 'ruby', contentMarkdown: '' }
    )

    expect(trackPicker()).toHaveTextContent('Ruby')
  })

  it('starts with no track when the link names one that is not offered', () => {
    renderComposer({ initialTrackSlug: 'nope', initialExerciseSlug: 'bob' })

    expect(trackPicker()).toHaveTextContent('No track')
    expect(within(exercisePicker()).getByRole('button')).toBeDisabled()
  })

  it('drops an exercise that the track doesn’t have', () => {
    renderComposer({ initialTrackSlug: 'python', initialExerciseSlug: 'nope' })

    expect(trackPicker()).toHaveTextContent('Python')
    expect(exercisePicker()).toHaveTextContent('No exercise')
  })

  it('offers only the track’s exercises, and clears the exercise when the track changes', () => {
    renderComposer({ initialTrackSlug: 'python', initialExerciseSlug: 'bob' })

    fireEvent.click(within(exercisePicker()).getByRole('button'))
    expect(
      within(exercisePicker()).getByRole('radio', { name: 'Sieve' })
    ).toBeInTheDocument()
    chooseTrack(/Ruby/)

    expect(exercisePicker()).toHaveTextContent('No exercise')
  })

  it('sends the track and exercise when the thread is created', async () => {
    ;(createThread as jest.Mock).mockResolvedValue({
      thread: { slug: 'hello', id: 3 },
    })
    renderComposer({ initialTrackSlug: 'python', initialExerciseSlug: 'sieve' })

    fireEvent.change(screen.getByLabelText('Title'), {
      target: { value: 'A thread about Sieve' },
    })
    fireEvent.change(screen.getByLabelText('Content'), {
      target: { value: 'Hello' },
    })
    fireEvent.click(screen.getByRole('button', { name: 'Create thread' }))

    await waitFor(() =>
      expect(createThread).toHaveBeenCalledWith({
        title: 'A thread about Sieve',
        categoryId: 'using',
        trackSlug: 'python',
        exerciseSlug: 'sieve',
        locale: null,
        contentMarkdown: 'Hello',
      })
    )
  })

  it('sends no track in a category without a track filter', async () => {
    ;(createThread as jest.Mock).mockResolvedValue({
      thread: { slug: 'hello', id: 3 },
    })
    render(
      <Composer
        target={{
          kind: 'new-thread',
          categories: [
            {
              ...category('announcements', 'Announcements'),
              isTrackSpecific: false,
            },
          ],
          initialCategoryId: 'announcements',
          initialTrackSlug: 'python',
        }}
        onClose={jest.fn()}
      />
    )

    fireEvent.change(screen.getByLabelText('Title'), {
      target: { value: 'A new track' },
    })
    fireEvent.change(screen.getByLabelText('Content'), {
      target: { value: 'Hello' },
    })
    fireEvent.click(screen.getByRole('button', { name: 'Create thread' }))

    await waitFor(() =>
      expect(createThread).toHaveBeenCalledWith(
        expect.objectContaining({ trackSlug: null, exerciseSlug: null })
      )
    )
  })
})

describe('Composer language', () => {
  const translation: ForumCategory = {
    ...category('translation', 'Translation'),
    isTrackSpecific: false,
    isLocaleSpecific: true,
    locales: [
      { code: 'de', name: 'Deutsch (German)' },
      { code: 'pt-BR', name: 'português do Brasil (Brazilian Portuguese)' },
    ],
  }

  function renderTranslation(initialLocale: string | null = null) {
    return render(
      <Composer
        target={{
          kind: 'new-thread',
          categories: [category('using', 'Using'), translation],
          initialCategoryId: 'translation',
          initialLocale,
        }}
        onClose={jest.fn()}
      />
    )
  }

  beforeEach(() => jest.clearAllMocks())

  it('offers a language in place of the track in a category about languages', () => {
    renderTranslation('pt-BR')

    expect(
      screen.getByRole('group', { name: 'Language (optional)' })
    ).toHaveTextContent('português do Brasil (Brazilian Portuguese)')
    expect(
      screen.queryByRole('group', { name: 'Track (optional)' })
    ).not.toBeInTheDocument()
  })

  it('sends the language when the thread is created', async () => {
    ;(createThread as jest.Mock).mockResolvedValue({
      thread: { slug: 'hello', id: 3 },
    })
    renderTranslation('de')

    fireEvent.change(screen.getByLabelText('Title'), {
      target: { value: 'Du or Sie?' },
    })
    fireEvent.change(screen.getByLabelText('Content'), {
      target: { value: 'Hello' },
    })
    fireEvent.click(screen.getByRole('button', { name: 'Create thread' }))

    await waitFor(() =>
      expect(createThread).toHaveBeenCalledWith(
        expect.objectContaining({ categoryId: 'translation', locale: 'de' })
      )
    )
  })
})

describe('Composer reply heading', () => {
  const author = { handle: 'maria' } as ForumUser
  const thread = { id: 7, slug: 'a-thread', title: 'A thread', author }

  it("names no one in a reply to the thread, without the thread's title", () => {
    render(<Composer target={{ kind: 'reply', thread }} onClose={jest.fn()} />)

    expect(
      screen.getByRole('heading', { name: 'Reply to this thread' })
    ).toBeInTheDocument()
    expect(screen.queryByText('A thread')).toBeNull()
  })

  it('is a second-level heading in the dock, under the thread’s title', () => {
    render(
      <Composer
        target={{ kind: 'reply', thread }}
        variant="docked"
        onClose={jest.fn()}
      />
    )

    expect(
      screen.getByRole('heading', { name: 'Reply to this thread', level: 2 })
    ).toBeInTheDocument()
  })

  it('starts a reply to the thread empty, which is not enough to post', () => {
    render(<Composer target={{ kind: 'reply', thread }} onClose={jest.fn()} />)

    expect(screen.getByLabelText('Content')).toHaveValue('')
    fireEvent.click(screen.getByRole('button', { name: 'Post reply' }))

    expect(screen.getByRole('alert')).toHaveTextContent(
      'Write something before posting.'
    )
  })

  it("doesn't post while an image is still uploading", () => {
    render(<Composer target={{ kind: 'reply', thread }} onClose={jest.fn()} />)
    fireEvent.change(screen.getByLabelText('Content'), {
      target: { value: '@maria Look:\n![Uploading cat.png (a1b2c3)…]()\n' },
    })

    fireEvent.click(screen.getByRole('button', { name: 'Post reply' }))

    expect(screen.getByRole('alert')).toHaveTextContent(
      'Wait for your images to finish uploading.'
    )
    expect(createPost).not.toHaveBeenCalled()
  })

  it("names the post's author in the heading and starts empty", () => {
    render(
      <Composer
        target={{
          kind: 'reply',
          thread,
          replyTo: { id: 2, number: 2, handle: 'kenji' },
        }}
        draft={{ contentMarkdown: '' }}
        onClose={jest.fn()}
      />
    )

    expect(
      screen.getByRole('heading', { name: 'Reply to kenji' })
    ).toBeInTheDocument()
    expect(screen.getByLabelText('Content')).toHaveValue('')
  })

  it('starts a reply to a quoted post with only the quote', () => {
    render(
      <Composer
        target={{
          kind: 'reply',
          thread,
          replyTo: { id: 2, number: 2, handle: 'kenji' },
        }}
        quote={{ id: 1, markdown: '@kenji wrote:\n> Hi\n\n' }}
        onClose={jest.fn()}
      />
    )

    expect(screen.getByLabelText('Content')).toHaveValue(
      '@kenji wrote:\n> Hi\n\n'
    )
  })

  it('adds a quote at the end while the editor is loading', () => {
    render(
      <Composer
        target={{ kind: 'reply', thread }}
        draft={{ contentMarkdown: 'One' }}
        quote={{ id: 1, markdown: '@kenji wrote:\n> Hi\n\n' }}
        onClose={jest.fn()}
      />
    )

    expect(screen.getByLabelText('Content')).toHaveValue(
      'One\n\n@kenji wrote:\n> Hi\n\n'
    )
  })

  it('keeps the button disabled after the reply is posted', async () => {
    ;(createPost as jest.Mock).mockResolvedValue({ post: { id: 9 } })
    render(
      <Composer
        target={{ kind: 'reply', thread }}
        variant="standalone"
        onClose={jest.fn()}
      />
    )
    fireEvent.change(screen.getByLabelText('Content'), {
      target: { value: '@maria Thanks' },
    })
    fireEvent.click(screen.getByRole('button', { name: 'Post reply' }))
    await waitFor(() => expect(createPost).toHaveBeenCalledTimes(1))
    // The publish has finished once the draft is deleted.
    await waitFor(() => expect(mockDiscard).toHaveBeenCalled())

    const button = screen.getByRole('button', { name: 'Posting…' })
    expect(button).toBeDisabled()
    fireEvent.click(button)
    expect(createPost).toHaveBeenCalledTimes(1)
  })

  it('names the author of the post being replied to', () => {
    render(
      <Composer
        target={{
          kind: 'reply',
          thread,
          replyTo: { id: 2, number: 2, handle: 'kenji' },
        }}
        onClose={jest.fn()}
      />
    )

    expect(
      screen.getByRole('heading', { name: 'Reply to kenji' })
    ).toBeInTheDocument()
  })
})

describe('Composer problems', () => {
  const thread = { id: 7, slug: 'a-thread', title: 'A thread' }

  it('marks the title until it is changed', () => {
    render(
      <Composer
        target={{ kind: 'new-thread', categories: [] }}
        onClose={jest.fn()}
      />
    )
    fireEvent.click(screen.getByRole('button', { name: 'Create thread' }))
    const title = screen.getByLabelText('Title')
    expect(title).toBeInvalid()
    expect(screen.getByRole('alert')).toHaveTextContent('Give your thread')

    fireEvent.change(title, { target: { value: 'H' } })

    expect(title).toBeValid()
    expect(screen.queryByRole('alert')).toBeNull()
  })

  it("doesn't promise a draft when an edit can't be saved", async () => {
    ;(updatePost as jest.Mock).mockRejectedValue(new Error('offline'))
    render(
      <Composer
        target={{
          kind: 'edit',
          thread,
          post: { id: 2, number: 2 },
          initialMarkdown: 'Hello',
        }}
        onClose={jest.fn()}
      />
    )
    fireEvent.click(screen.getByRole('button', { name: 'Save changes' }))

    expect(await screen.findByRole('alert')).toHaveTextContent(
      "We couldn't save your changes. They're still here, so please try again."
    )
  })

  it('asks someone who was logged out to copy their post', async () => {
    ;(updatePost as jest.Mock).mockRejectedValue(new LoggedOutError())
    render(
      <Composer
        target={{
          kind: 'edit',
          thread,
          post: { id: 2, number: 2 },
          initialMarkdown: 'Hello',
        }}
        onClose={jest.fn()}
      />
    )
    fireEvent.click(screen.getByRole('button', { name: 'Save changes' }))

    expect(await screen.findByRole('alert')).toHaveTextContent(
      "You've been logged out. Copy your post, then log in and try again."
    )
  })
})
