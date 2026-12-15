# Tasks

Tasks are an org-wide list of the work happening across Exercism's GitHub issues, pull requests and forum threads.
Exercism's agent (`exercism-agent`, the system user) groups these items into tasks and says who each task is waiting on.
The website records the items and notes when anything happens on them.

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

## Private repos

The org webhooks also deliver events from private repos.
`github_issues.private_repo` and `github_pull_requests.private_repo` record whether the item's repo is private, from the webhook's `repository.private` and the resync's `isPrivate`.
An update that doesn't say (such as a job queued before the flag existed) leaves the flag as it is.
