import type {
  ForumSharedProps,
  ForumTrack,
  PaginationMeta,
} from '@/components/forum/types'
import type { PageMeta } from '@/inertia/PageHead'

export type TaskItemType =
  | 'github_issue'
  | 'github_pull_request'
  | 'forum_thread'

// A GitHub issue's state is open or closed, and a pull request's is open,
// closed or merged. A forum thread has none.
export type TaskItemState = 'open' | 'closed' | 'merged'

export interface TaskItem {
  type: TaskItemType
  title: string
  url: string
  // A GitHub issue's or pull request's repo, number and state.
  repo?: string
  number?: number
  state?: TaskItemState
  // A forum thread's category.
  category?: string
  track: ForumTrack | null
  // Has activity that Exercism's agent hasn't looked at yet.
  isPending: boolean
}

export interface TaskPerson {
  handle: string
  avatarUrl: string
}

export interface TaskSummary {
  uuid: string
  title: string
  // Only the items the viewer could open themselves.
  items: TaskItem[]
  waitingOn: TaskPerson[]
  contributors: TaskPerson[]
  // The earliest activity that Exercism's agent hasn't looked at yet. While
  // there is some, the task is outdated.
  pendingSince: string | null
  latestActivityAt: string | null
  // Null for a signed-out visitor.
  viewerState: { isWatching: boolean } | null
}

// The signed-in person's own lists.
export type MineList = 'waiting_on' | 'contributed' | 'watching'

export interface TaskFilters {
  mine: MineList | null
  // Handles.
  waitingOn: string | null
  person: string | null
  // A repo's full name, such as "exercism/ruby".
  repo: string | null
  // A track's slug.
  track: string | null
}

export interface TaskCounts {
  all: number
  waitingOn: number
  contributed: number
  watching: number
}

export interface TaskChoices {
  repos: string[]
  tracks: ForumTrack[]
  people: TaskPerson[]
}

export type TasksIndexProps = ForumSharedProps & {
  tasks: { results: TaskSummary[]; meta: PaginationMeta }
  // Null for a signed-out visitor.
  counts: TaskCounts | null
  filters: TaskFilters
  choices: TaskChoices
  meta: PageMeta
}
