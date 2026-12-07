# How the running of tests works

This file documents how students' tests are run and handled on the website side of things.

## Normal Submission

A normal test run starts in `Submission::Create` from which we call `Submission::TestRun::Init.(submission)`
This does two things:

1. It creates the tooling job, which starts the actual test-running process on our infrastructure.
2. It updates the status of various bits:
   - It sets the submission's status to be "queued"
   - If the submission is also the latest iteration's submission (ie it's just been submitted via the CLI) then the iteration statuses (latest + published) get set.

At this stage, the tests run, and then eventually `Submission::TestRun::Process` is called.
This does a few things.

1. Firstly, it creates the test run record.
2. It then checks to see what's happened and updates the status accordingly.
3. It then sets the solution statuses for published and iteration statuses if appropriate.
4. It broadcasts out via websockets to anyting listening, in either the editor or the iterations lists.

## Running HEAD test runs

Whenever the solution is updated (for example the published iteraton is changed), or its exercise is updated, we generally want to check whether a new HEAD test run should be run.
To do this we call `Solution::QueueHeadTestRun` (generally from the solution model in an `after_update_commit`, but also via other means we'll discuss in a future section.

This command is split into two sections: Updating the latest submission, and the latest published submission (which is what shows in the search indexes as whether the solution is up-to-date and passes the latest tests).
Both of these follow the same pattern:

- Check we're not using force (we're not)
- Check to see if we already have a passing/failing latest iteration and just use it if so
- Else queue up a latest test run.

For 99% of the time this whole process is a no-op.

# Automatically running HEAD tests.

When an exercise moves to a new commit, we work out whether solutions need their tests re-running against it.
This happens in a `before_update` in Exercise, which calls `Exercise::DetermineGitImportantFilesHash`.

The exercise's `git_important_files_hash` identifies the last version whose tests mattered.
If the important files changed in a way that could change test results, the exercise takes the hash of the new files.
An `after_update_commit` in Exercise then calls `Exercise::QueueSolutionHeadTestRuns`.
(Sometimes the tests don't need re-running, for example if the only changes are docs or a maintainer has specifically said that they don't want to rerun the tests using the `[no important files changed]` flag in the commit.
See the next section for details on this).

Presuming we're ploughing ahead, firstly, all solutions are marked out of date in the search index.
We then enqueue test runs (via Sidekiq) for all published solutions for this exercise.
The big difference here is that we pass the new `git_sha` into the `Submission::TestRun::Init` command.
This causes the test runs to be associated with the latest version of the exercise not the original one.

When a test run comes back, it goes through the normal `Submission::TestRun::Process` process.
If the tests still pass, then we update the latest iteration and processed iteration.
This also has the side effect (via `Solution::SyncLatestIterationHeadTestsStatus`) of calling `Solution::AutoUpdateToLatestExerciseVersion`, which updates the `git_sha` and `git_important_files_hash` on the submission.

## Tutorial exercises

`Exercise::QueueSolutionHeadTestRuns` queues nothing for a tutorial exercise (`hello-world`).
These exercises have the most published solutions of any exercise, and their community solutions pages are never shown, so almost nobody would see the results.

When the tests of a tutorial exercise change, its solutions become out of date and keep the head tests status they had before.
A solution gets a HEAD test run the next time it is updated, through the `after_update_commit` in Solution.
A student can also update the solution from the exercise page, which runs the tests against the latest version.

# Skipping head test runs

If a commit doesn't need the tests re-running, the exercise keeps its `git_important_files_hash` and only its `git_sha` moves on.
Solutions, submissions and test runs that store that hash still match the exercise, so they stay up to date and nothing is rewritten.

These rows keep the `git_sha` they were created with.
A solution that is up to date uses the exercise's latest files (`Solution#effective_git_sha` and `Solution#effective_git_slug`, which `Git::Exercise.for_solution` uses), and new submissions store those values.
A solution that is out of date uses the `git_sha` and `git_slug` it stores until the student updates it.

A test run takes its `git_important_files_hash` from the submission (for a run against the submission's own `git_sha`) or from the exercise (for a HEAD run), because the kept hash is not the hash of the files at that commit.
The exercise can move on to another kept commit while a HEAD run is still running, so `Submission::TestRun::Init` records the exercise's hash in the tooling job's `context` when it queues a run at the exercise's `git_sha`, and `Submission::TestRun::Process` gives that hash to the test run.
