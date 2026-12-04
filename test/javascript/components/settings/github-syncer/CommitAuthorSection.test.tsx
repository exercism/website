import React from 'react'
import { render, screen, waitFor, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import '@testing-library/jest-dom/extend-expect'
import GitHubSyncerForm, {
  GitHubSyncerFormProps,
} from '@/components/settings/github-syncer/GitHubSyncerForm'

const props: GitHubSyncerFormProps = {
  links: {
    connectToGithub: '',
    linkGithub: '',
    settings: '/settings/github_syncer',
    syncTrack: '',
    syncEverything: '',
  },
  isUserConnected: true,
  isUserInsider: false,
  isGithubLinked: true,
  githubUsername: 'gh-user',
  syncer: {
    enabled: true,
    repoFullName: 'gh-user/solutions',
    syncOnIterationCreation: true,
    syncExerciseFiles: true,
    commitAsUser: true,
    processingMethod: 'pull_request',
    mainBranchName: 'main',
    commitMessageTemplate: '',
    pathTemplate: '',
  },
  tracks: [],
  defaultPathTemplate: '',
  defaultCommitMessageTemplate: '',
}

test('a user who is not an Insider can save the commit author', async () => {
  const fetchMock = jest.fn().mockResolvedValue({ ok: true })
  global.fetch = fetchMock

  render(<GitHubSyncerForm {...props} />)

  expect(
    screen.getByText(/count towards your GitHub contribution graph/)
  ).toBeInTheDocument()
  expect(
    screen.getByText(/your real email address stays private/)
  ).toBeInTheDocument()

  await userEvent.click(screen.getByRole('button', { name: 'The syncer bot' }))
  const heading = screen.getByRole('heading', { name: 'Commit author' })
  // eslint-disable-next-line testing-library/no-node-access -- every section has a "Save changes" button, and the section has no accessible name to find it by
  const section = heading.closest('section') as HTMLElement
  await userEvent.click(
    within(section).getByRole('button', { name: 'Save changes' })
  )

  await waitFor(() => expect(fetchMock).toHaveBeenCalled())
  expect(JSON.parse(fetchMock.mock.calls[0][1].body)).toEqual({
    github_solution_syncer: { commit_as_user: false },
  })
})
