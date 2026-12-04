import React from 'react'
import { render, screen, within } from '@testing-library/react'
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
  isUserInsider: true,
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
    pathTemplate: 'solutions',
  },
  tracks: [],
  defaultPathTemplate: '$track_slug/$exercise_slug/$iteration_idx',
  defaultCommitMessageTemplate: '',
}

test('an invalid path template shows the placeholders as code, not raw HTML', async () => {
  const fetchMock = jest.fn()
  global.fetch = fetchMock

  render(<GitHubSyncerForm {...props} />)

  const heading = screen.getByRole('heading', { name: 'File structure' })
  // eslint-disable-next-line testing-library/no-node-access -- every section has a "Save changes" button, and the section has no accessible name to find it by
  const section = heading.closest('section') as HTMLElement
  await userEvent.click(
    within(section).getByRole('button', { name: 'Save changes' })
  )

  const error = within(section).getByText(/Your path template must include/)
  expect(error).toHaveTextContent(
    'Your path template must include either $track_slug or $track_title, and either $exercise_slug or $exercise_title.'
  )
  expect(error.textContent).not.toContain('<code>')
  expect(within(error).getByText('$track_slug').tagName).toBe('CODE')
  expect(fetchMock).not.toHaveBeenCalled()
})
