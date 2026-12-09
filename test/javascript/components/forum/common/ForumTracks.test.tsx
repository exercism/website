import React from 'react'
import {
  act,
  fireEvent,
  render,
  screen,
  waitFor,
  within,
} from '@testing-library/react'
import { ForumTracks } from '@/components/forum/common/ForumTracks'
import { TrackPicker } from '@/components/forum/common/TrackPicker'
import { forgetForumTracks } from '@/hooks/forum/use-forum-tracks'
import { fetchTracks } from '@/utils/forum/api'
import { reportError } from '@/utils/forum/report-error'

jest.mock('@/utils/forum/api', () => ({ fetchTracks: jest.fn() }))
jest.mock('@/utils/forum/report-error', () => ({ reportError: jest.fn() }))

const ruby = {
  slug: 'ruby',
  title: 'Ruby',
  iconUrl: 'https://example.test/ruby.svg',
}
const python = {
  slug: 'python',
  title: 'Python',
  iconUrl: 'https://example.test/python.svg',
}

// A promise that the test resolves or rejects when it chooses.
function deferred<T>() {
  let resolve!: (value: T) => void
  let reject!: (error: unknown) => void
  const promise = new Promise<T>((res, rej) => {
    resolve = res
    reject = rej
  })
  return { promise, resolve, reject }
}

function Picker({
  label,
  value = null,
  onChange = jest.fn(),
  dropUnlisted,
}: {
  label: string
  value?: string | null
  onChange?: (slug: string | null) => void
  dropUnlisted?: boolean
}) {
  return (
    <ForumTracks>
      {(tracks) => (
        <TrackPicker
          ariaLabel={label}
          anyLabel="Any track"
          tracks={tracks}
          value={value}
          current={value === 'ruby' ? ruby : null}
          onChange={onChange}
          dropUnlisted={dropUnlisted}
        />
      )}
    </ForumTracks>
  )
}

const loading = () =>
  screen.queryByRole('status', { name: 'Loading the tracks' })

describe('ForumTracks', () => {
  beforeEach(() => {
    jest.clearAllMocks()
    forgetForumTracks()
  })

  it('shows a spinner and the chosen track until the list arrives', async () => {
    const request = deferred<(typeof ruby)[]>()
    ;(fetchTracks as jest.Mock).mockReturnValue(request.promise)

    render(<Picker label="Track" value="ruby" />)

    expect(loading()).toBeInTheDocument()
    const picker = screen.getByRole('group', { name: 'Track' })
    expect(picker).toHaveTextContent('Ruby')

    await act(async () => request.resolve([python, ruby]))

    expect(loading()).toBeNull()
    fireEvent.click(within(picker).getByRole('button'))
    expect(
      within(picker).getByRole('radio', { name: /Python/ })
    ).toBeInTheDocument()
  })

  it('fetches the list once for every picker on the page, and keeps it', async () => {
    ;(fetchTracks as jest.Mock).mockResolvedValue([python, ruby])

    const { unmount } = render(
      <>
        <Picker label="First" />
        <Picker label="Second" />
      </>
    )
    await waitFor(() => expect(loading()).toBeNull())
    unmount()
    render(<Picker label="Later" />)

    expect(loading()).toBeNull()
    expect(fetchTracks).toHaveBeenCalledTimes(1)
  })

  it('hands an empty list over if the tracks cannot load, and tries again next time', async () => {
    const error = new Error('offline')
    ;(fetchTracks as jest.Mock).mockRejectedValueOnce(error)
    const onChange = jest.fn()

    const { unmount } = render(
      <Picker label="Track" value="ruby" onChange={onChange} dropUnlisted />
    )
    await waitFor(() => expect(loading()).toBeNull())

    expect(reportError).toHaveBeenCalledWith(error)
    expect(screen.getByRole('group', { name: 'Track' })).toHaveTextContent(
      'Ruby'
    )
    expect(onChange).not.toHaveBeenCalled()
    unmount()
    ;(fetchTracks as jest.Mock).mockResolvedValue([python])
    render(<Picker label="Track" />)

    await waitFor(() => expect(loading()).toBeNull())
    expect(fetchTracks).toHaveBeenCalledTimes(2)
  })

  it('lets a picker drop a track that the list does not have', async () => {
    ;(fetchTracks as jest.Mock).mockResolvedValue([python])
    const onChange = jest.fn()

    render(
      <Picker label="Track" value="nope" onChange={onChange} dropUnlisted />
    )
    expect(onChange).not.toHaveBeenCalled()

    await waitFor(() => expect(onChange).toHaveBeenCalledWith(null))
  })
})
