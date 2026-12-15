# Tasks

Tasks are an org-wide list of the work happening across Exercism's GitHub issues, pull requests and forum threads.
Exercism's agent (`exercism-agent`, the system user) groups these items into tasks and says who each task is waiting on.
The website records the items and notes when anything happens on them.

## Tasks

`Task` is a top-level model with a `uuid` and a `title`.

- `task_items` (`TaskItem`) links a task to any number of GitHub issues, GitHub pull requests and forum threads, through a polymorphic `item`.
  An item belongs to one task at most, so linking it to a task moves it from any other.
  `Github::Issue`, `Github::PullRequest` and `Forum::Thread` each have `task`.
- `task_people` (`TaskPerson`) holds the people a task is waiting on (`waiting_on`) and its contributors (`contributor`).
  People are website users.
- `task_watches` (`TaskWatch`) holds who watches a task, with a `watching` flag.
  A row with `watching: false` means the user chose to unwatch it.
  When someone is added to `waiting_on` or the contributors, `Task::AutoWatch` starts them watching, unless they already have a row.

Only `exercism-agent` creates tasks and changes them.

## The page

`/contributing/tasks` (`Contributing::TasksController#index`) is an Inertia page in the forum's style.
Its page object is `Inertia::Contributing::Tasks`, and its React page is `pages/Contributing/Tasks/Index.tsx`, with its components in `components/tasks/`.
Anyone can see it, and a signed-out visitor's copy is cached for ten minutes, as the forum's lists are.

- Each person sees only the items they could open themselves (`TaskItem.visible_to`), and a task with none of them is hidden from them.
  Forum threads follow `Forum::Thread.visible_to(user)`.
  The website doesn't know who can open a private repo, so items in private repos are hidden from everyone on the page.
- `Task::Filter` applies the filters, which are all in the query string:
  `mine` (`waiting_on`, `contributed` or `watching`, for the signed-in person's own lists, which need sign-in), `waiting_on` and `person` (handles), `repo` (a full name such as `exercism/ruby`) and `track` (a slug).
  `person` lists the tasks waiting on the person or that they contributed to.
  `track` matches GitHub items in the track's repos (`Track.slug_from_repo`) and forum threads about the track.
- `Task::Retrieve` lists the latest activity on the visible items first, 30 to a page.
- `Task::SerializeForViewer` gives each task its visible items, who it is waiting on, its contributors and whether the viewer watches it.
  A task is outdated while one of its visible items has `agent_pending_since` set, and the row shows "New activity" with the earliest of those times.
- Anyone signed in can watch or unwatch a task they can see with `POST` and `DELETE /api/v2/tasks/:uuid/watch`, which return `{ is_watching }`.

## The agent's API

`exercism-agent` uses these endpoints with its Bearer token.
Everyone else gets a 403 (`task_agent_only`).
Items are named by a type (`github_issue`, `github_pull_request` or `forum_thread`) and the website's id.
People are named as `{ "handle": "..." }` or `{ "github_username": "..." }`, and a request that names someone without an account is a 400 (`task_unknown_people`) that lists them in `names`.

| What                            | Endpoint                                                                | Response                                                                                                |
| ------------------------------- | ----------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------- |
| Pending items                   | `GET /api/v2/tasks/pending_items?page=&per_page=<up to 100>`            | `{ items, meta: { current_page, total_count, total_pages } }`, the earliest `agent_pending_since` first |
| Create a task                   | `POST /api/v2/tasks` with `title` and `items: [{ type, id }]`           | `{ task }` (201)                                                                                        |
| Change its title                | `PATCH /api/v2/tasks/:uuid` with `title`                                | `{ task }`                                                                                              |
| Link an item                    | `POST /api/v2/tasks/:uuid/items` with `type` and `id`                   | `{ task }`                                                                                              |
| Unlink an item                  | `DELETE /api/v2/tasks/:uuid/items/:type/:id`                            | `{ task }`                                                                                              |
| Change its people               | `PATCH /api/v2/tasks/:uuid/people` with `waiting_on` and `contributors` | `{ task }`                                                                                              |
| Mark an item handled            | `PATCH /api/v2/tasks/items/:type/:id/handled` with `last_activity_at`   | `{ cleared, item }`                                                                                     |
| Mark an item as needing no task | `PATCH /api/v2/tasks/items/:type/:id/no_task` with `last_activity_at`   | `{ cleared, item }`                                                                                     |

`waiting_on` replaces the list, and `contributors` adds to it.
A key that is left out leaves its list alone.

Each item (`Task::SerializeItem`) has its `type`, `id`, `title`, `url`, `last_activity_at` and `agent_pending_since`, and the `task` it belongs to or null.
An issue or pull request also has `repo`, `number`, `state` and `is_private`, and a thread has `category` and `is_visible`.
The times keep their microseconds.
A task (`Task::Serialize`) has its `uuid`, `title`, the handles in `waiting_on` and `contributors`, and its `items`.

To mark an item handled, the agent sends back the `last_activity_at` it read.
If nothing newer has arrived, the website clears `agent_pending_since` and `cleared` is true.
If something newer has arrived, `agent_pending_since` stays as it is, so the next run reads from there again, and `cleared` is false.
Marking an item as needing no task also unlinks it from its task.

The website stores no comment text.
The agent reads forum posts through the forum's API and GitHub comments from GitHub itself.

## Activity

`github_issues`, `github_pull_requests` and `forum_threads` include `TracksActivity`, which gives them two columns:

- `last_activity_at` is the website's own clock, to the microsecond, at the moment it received the latest activity.
- `agent_pending_since` is the time of the earliest activity that `exercism-agent` hasn't handled.
  `record_activity!(occurred_at)` sets it to the activity's own time (a comment's or review's timestamp), or to the time received for events without one (labels, pushes, state changes).
  It never moves forward, so an older comment that arrives late moves it back.

`Github::Issue.agent_pending` (and the same scope on the other two models) lists the items with unhandled activity.
Activity by `exercism-agent` counts like anyone else's.

### What counts as activity

| Source                                                                            | Counts                                                                                                                                                                                     | Where                                                        |
| --------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ------------------------------------------------------------ |
| `issues` webhook                                                                  | `opened` (at the issue's own time), `closed`, `reopened`, `labeled`, `unlabeled`, `assigned`, `unassigned`                                                                                 | `ProcessIssueUpdateJob`                                      |
| `pull_request` webhook                                                            | `opened` (at the pull request's own time), `synchronize`, `ready_for_review`, `review_requested`, `assigned`, `unassigned`, `labeled`, `unlabeled`, `closed` (merged included), `reopened` | `ProcessPullRequestUpdateJob`                                |
| `issue_comment`, `pull_request_review` and `pull_request_review_comment` webhooks | A new comment, a submitted or dismissed review, and a new review comment                                                                                                                   | `POST /webhooks/activity_updates`, `RecordGithubActivityJob` |
| The forum                                                                         | Every new post, replies included                                                                                                                                                           | `Forum::Post::Create`                                        |

Edits to comments and descriptions, and CI results, don't count.
GitHub sends a pull request's comments as `issue_comment` events with `issue.pull_request` set, so they count on the pull request.
Activity on an issue or pull request the website doesn't know yet is ignored, and the weekly resync picks it up.

The pull request job fetches the reviews from GitHub only for the actions that reputation tokens look at (`closed`, `edited`, `opened`, `reopened`, `labeled`, `unlabeled`).
For the other actions it leaves the stored reviews as they are.

### Repairing missed webhooks

The weekly resyncs (`Github::Issue::SyncRepo` and `Github::PullRequest::SyncRepo`) don't mark items for activity.
They fetch each item's `updatedAt` from GitHub, and `Github::RepairMissedActivity` marks an item if GitHub's time is later than its `last_activity_at`.
An open item that the website didn't know before the resync is marked too, because its `opened` webhook was missed.
An item from before activity was tracked (with no `last_activity_at`) starts from GitHub's time without being marked.

## The backfill

`bin/rails tasks:backfill` (`Task::MarkOpenGithubItemsPending`) marks every open issue and pull request in the org's public repos as pending once, so that `exercism-agent` sorts them into tasks.
It uses the issues and pull requests the website already has, so running the weekly syncs first makes the list current.
It keeps an item's earlier unhandled activity.

## Private repos

The org webhooks also deliver events from private repos.
`github_issues.private_repo` and `github_pull_requests.private_repo` record whether the item's repo is private, from the webhook's `repository.private` and the resync's `isPrivate`.
An update that doesn't say (such as a job queued before the flag existed) leaves the flag as it is.
