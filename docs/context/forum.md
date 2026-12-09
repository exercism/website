# The forum

Exercism's forum is at `/forum`. Rails controllers serve its pages as Inertia pages, as described in "Inertia pages" in `AGENTS.md`. Each action renders a page object from `app/inertia/forum/`, which knows the page's React component and works out its props. Inertia is only for these GET page visits. Every write goes from React to the JSON API (see "Writes"). The forum is in English only, so its routes are in `config/routes/website_en.rb`.

Props reach React with camelCase keys (`viewerState`, `threadStates`), so the forum's types in `components/forum/types.ts` use camelCase. This page names props the way React reads them, except where it says otherwise.

## Before we merge

Some of the forum's new design has no functionality behind it yet. The numbers and names are made up, in `app/javascript/utils/forum/placeholders.ts`, so the branch must not be merged until each of these is built (or its design is taken out):

| What the design shows                                                                         | Where it shows                                     | What it needs                                                                                                                                             |
| --------------------------------------------------------------------------------------------- | -------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Counts in the "Filter" dropdown                                                               | `threads/ThreadFilterMenu.tsx`                     | Backend: a count for each `mine` and `status` choice, for the list as filtered.                                                                           |
| How many people are watching                                                                  | `thread/ThreadNumbers.tsx`                         | Backend: a watchers count on the thread. Frontend: change it in `watchChanged` and `postAdded`.                                                           |
| Everyone in the thread in the list's People column                                            | `threads/ThreadRow.tsx`                            | Backend: the first few participants of each thread in the list. It shows the real starter and last poster today.                                          |
| Maintainer and Super-mentor tags                                                              | `common/RoleTag.tsx`                               | Backend: the role in `Forum::SerializeAuthor`.                                                                                                            |
| "Marked as solved by"                                                                         | `post/AnswerBox.tsx`                               | Backend: record who marked the answer, and send it with `resolution_post`. It shows the thread's author today, which is wrong when a moderator marked it. |
| Who solved it, and the answer's first lines, when the answer is on another page of the thread | `post/AnswerBox.tsx`                               | Backend: the answer's author and an excerpt in `resolution_post`. Until then the box only links to the answer.                                            |
| The Watch switch                                                                              | `thread/ThreadWatchToggle.tsx`                     | Backend: notifications for watched threads. Nothing sends them yet.                                                                                       |
| The exercise's and track's pictures                                                           | `thread/ExerciseLink.tsx`, `common/TrackLabel.tsx` | Backend: `icon_url` for the thread's track and exercise. The URLs are guessed from the slugs today.                                                       |

## Where things are

| What                          | Where                                                                      |
| ----------------------------- | -------------------------------------------------------------------------- |
| Page controllers              | `app/controllers/forum/`                                                   |
| Page objects                  | `app/inertia/forum/`                                                       |
| JSON endpoints                | `app/controllers/api/forum/`, under `/api/v2/forum`                        |
| Commands, models, serializers | `app/commands/forum/`, `app/models/forum/`, `app/serializers/forum/`       |
| Pages                         | `app/javascript/pages/Forum/`                                              |
| Components and their types    | `app/javascript/components/forum/`, with CSS modules beside the components |
| Hooks and helpers             | `app/javascript/hooks/forum/`, `app/javascript/utils/forum/`               |

## Pages

| URL                                                             | Action                           | Page object                 | Component             |
| --------------------------------------------------------------- | -------------------------------- | --------------------------- | --------------------- |
| `/forum` and `/forum/<category>/...` (see "The thread list")    | `Forum::ThreadsController#index` | `Inertia::Forum::Threads`   | `Forum/Threads/Index` |
| `/forum/search?q=` (one `q`, holding the words and the filters) | `Forum::SearchController#index`  | `Inertia::Forum::Search`    | `Forum/Search/Index`  |
| `/forum/t/<slug>/<id>` and `/<post number>`                     | `Forum::ThreadsController#show`  | `Inertia::Forum::Thread`    | `Forum/Threads/Show`  |
| `/forum/new` (`?category=<key>&track=<slug>&exercise=<slug>`)   | `Forum::ThreadsController#new`   | `Inertia::Forum::NewThread` | `Forum/Threads/New`   |
| `/forum/t/<slug>/<id>/reply` (`?to=<post number>`)              | `Forum::PostsController#new`     | `Inertia::Forum::NewReply`  | `Forum/Posts/New`     |

Each controller finds the records, checks who may see them and sets the caching, then renders its page object. Every page object inherits from `Inertia::Forum::Page`, which gives every page the `viewer` prop and the optional `new_thread` prop (the new-thread composer's data, sent when a page asks for it). The composer pages declare `access :private`, and the others `access :public`.

Every page renders on the server, for every visitor, as every Inertia page does. The composer only works in the browser, so `Forum/Posts/New` renders a spinner on the server and in the browser's first render, then the composer once the page has hydrated (`useHydrated`). `Forum/Threads/New` only shows a spinner while it opens the composer over the thread list. A thread URL with the wrong slug redirects permanently to the right one. A URL with a post number shows the page that holds that post and scrolls to it.

## Categories, tracks and exercises

The forum has a fixed set of categories, in this order: Announcements and behind the scenes, Programming, Bugs, problems and questions (with the subcategories Questions, Translation, Accessibility, Content, Account and Other), Building Exercism (with the subcategories Maintainer admins and Moderators), Off-topic and Bootcamp. They are defined in code, in the `DEFINITIONS` constant in `Forum::Category`, and there is no table for them, so changing a category needs a deploy. A category's list is at `/forum/<slug>`, or `/forum/<parent>/<slug>` for a subcategory (an area), such as `/forum/support/account` (see "The thread list"). Bugs, problems and questions was called Bugs and problems, at `/forum/bugs-and-problems`, and `Forum::FORMER_CATEGORY_SLUGS` lists old slugs like that one. The routes redirect a list's URL with an old slug, such as `/forum/bugs-and-problems/translation/ruby` or `/forum/c/bugs-and-problems/translation`, to its URL now.

Each category has a key that never changes, such as `programming` or `support_translation`, and a subcategory has its own key. `forum_threads`, `forum_drafts` and `forum_category_watches` store the key in a string column called `category`. `Forum::Category::Type` turns the key into a `Forum::Category` when the column is read, so `thread.category.name` works, and a query can name categories or keys: `where(category: [category, *category.subcategories])`. In JSON a category's `id` is its key, and the API's `category_id` params and the new-thread URL's `?category=` take the key. The slug is in the list's URL, so when a slug changes, add the old one to `Forum::FORMER_CATEGORY_SLUGS` to keep links to the list working. `Forum::Category.find(key)`, `find_by(key:)` and `from_path("support/translation")` look categories up.

`Forum::Category#threads_count` counts the category's own threads that aren't deleted, and leaves out its subcategories' threads, so a parent's count never includes an area the viewer can't see. `Forum::Category.threads_counts` makes one grouped count for every category and caches it for a minute. A deleted thread is in no count, so a category's count is the same for everyone who can see the category. The counts on the list's cards come from `Forum::Thread::CountUnseenByCategory`, which counts the viewer's unread and new threads in each category, and adds each category's areas to it.

Each category has an audience and two flags. A subcategory takes its parent's flags.

- `audience` limits the category to one group of users, and it is a 404 for everyone else. `everyone` is the default. `bootcamp` is for the bootcamp's attendees and mentors (`bootcamp_attendee` and `bootcamp_mentor` on the user's data), as the Discourse groups were, and for moderators. `moderators` is for moderators (`moderator?`, which admins have too). `maintainer_admins` is for maintainer admins (`maintainer_admin?`, which admins have too). Plain maintainers and moderators who aren't maintainer admins can't see the Maintainer admins area. `Forum.audiences(user)` lists the audiences a user belongs to. A subcategory has its own audience, and only the people who can see its parent can see it. To add a group of users, add an audience to `Forum::Category::AUDIENCES` and say in `Forum.audiences` who belongs to it.

The scopes `Forum::Category.visible_to(user)` and `Forum::Thread.visible_to(user)` apply the audiences everywhere: every thread list and its counts (`Forum::Thread::Filter`), the thread page, search, the API, category watches and the categories offered in the composer and to moderators sorting a thread. So a bootcamp member sees Bootcamp threads in All threads and its count, a moderator sees Bootcamp and Moderators threads there too, and a maintainer admin sees Maintainer admins threads. A signed-out visitor sees only the categories for everyone, so the cached copy of a list is the same for every signed-out visitor, and signed-in users' lists are never cached (see Caching).

- `moderators_only_threads` means only moderators start threads in it, and anyone can reply (Announcements). The composer offers only the categories the user can start a thread in, and the API refuses the others with `forum_category_moderators_only`.
- `track_specific` means the list has a track filter for it (Programming, Bugs, problems and questions, Building Exercism).

A thread can name the website's `Track` (`track_id`) and an `Exercise` (`exercise_id`), and both are optional. An exercise must belong to the thread's track. A thread with no track is General. There are no free-form tags. Moderators change a thread's category, track and exercise from the thread page, which calls `PATCH /api/v2/forum/threads/:id` (see "Writes").

## The thread list

`/forum` and `/forum/<category>/...` are one page, `Forum/Threads/Index`. The URL holds every choice, and each choice is an Inertia visit that reloads only the props in `THREAD_LIST_PROPS` (`utils/forum/partial-reloads.ts`). `threadListPath` in `utils/forum/urls.ts` builds the URLs in React, and `forum_category_path(category, track:, exercise:, **query)` (a `direct` route in `config/routes/website_en.rb`) builds them in Rails.

The category, area, track and exercise are in the path, so that each track's and exercise's list has its own URL that search engines can index:

| Path                                  | Lists                                                      |
| ------------------------------------- | ---------------------------------------------------------- |
| `/forum/off-topic`                    | A category                                                 |
| `/forum/programming/ruby`             | A category's threads about a track (`track_specific` only) |
| `/forum/programming/ruby/bob`         | A category's threads about one of the track's exercises    |
| `/forum/programming/general`          | A category's threads about no track                        |
| `/forum/support/translation`          | An area. The area comes before the track                   |
| `/forum/support/translation/ruby/bob` | An area's threads about an exercise                        |
| `/forum/support/ruby`                 | A category with areas, without an area, about a track      |

`Forum::ResolveListPath` reads the path. A path that names nothing (an unknown track or exercise, a track in a category not about tracks, or too many parts) is a 404. Each word has one meaning where it stands, so `Forum::RESERVED_CATEGORY_SLUGS` (the forum's own route words: `t`, `c`, `search` and `new`) can't be a category's slug, and `Forum::RESERVED_TRACK_SLUGS` (`general` and the areas' slugs) can't be a track's slug. `test/models/forum/reserved_slugs_test.rb` checks the categories and every known track against them, and `Forum::ResolveListPath` reports to Sentry if a request finds a track with a reserved slug. An exercise only ever follows a track, so its slug can't be ambiguous.

The old URLs redirect permanently: `/forum/c/<slug>` and `/forum/c/<parent>/<slug>`, and any list URL with `?track=` or `?exercise=`. The other choices stay in the query string:

| Query            | Meaning                                                                                                                                                        |
| ---------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `?mine=a,b`      | `started`, `involved` (the user has a post that isn't deleted) and `watching`. With more than one, a thread that matches any of them is listed. Needs sign-in. |
| `?status=solved` | Or `unsolved`: the threads with or without an answer. Anyone can use it.                                                                                       |
| `?order=top`     | Sort by likes and replies. The default is the latest activity.                                                                                                 |
| `?filter=unread` | Or `new`. The personal lists need sign-in.                                                                                                                     |
| `?page=`         | The page.                                                                                                                                                      |

The cards on the left are "All threads" and each category, with its description and, for a signed-in user, how many of its threads are unread or new (`Forum::Thread::CountUnseenByCategory`). That count ignores the list's filters. The Unread and New tabs' counts follow them (`Forum::Thread::CountUnseen`). When Bugs, problems and questions is selected, its areas show as a dropdown in its card, and "All areas" is the parent. When the selected category is `track_specific`, a track dropdown shows in its card. The dropdown doesn't offer General, but `/forum/<category>/general` still works. There is no exercise dropdown, and an exercise's list is reached from its URL or a thread's breadcrumbs. Choosing a category resets the track and exercise, choosing an area keeps them, and choosing a track resets the exercise. Choosing a category keeps `mine`, the status, the order and the personal list. On a phone the cards fold behind a "Categories and filters" button.

Each top-level category has its own colour and icon, set by its slug in `components/forum/categories/category-tone.ts`, and an area takes its parent's. The colour shows on the category's card and as the square before its name on each thread. The light themes' colours are in `layout/ForumTheme.module.css`, and the dark themes use the fallbacks in `categories/CategoryTone.module.css`. A solved thread has a Solved tag (`StatusTag`), and the People column has the avatars of who started the thread and who posted last. A pinned thread has a pin before its title. A thread row shows its track as a label with its icon, and shows nothing for a thread with no track.

Every page but the search page has the search box and the Start new thread button in the breadcrumbs' row (`ForumActions`). On the thread list, the row has the name "Community Forum" in place of the trail. On a list of one category the button starts the thread in that category and track, unless only moderators can start threads there.

`Forum::Thread::Filter` makes the query for all the filters, `Retrieve` orders and pages it, and `CountUnseen` and `CountUnseenByCategory` count. A signed-out visitor's list has no `mine` or personal list, so it is public and cached.

Above the list, on the right, are the Latest, Top, Unread and New tabs, and a "Filter" dropdown with a checkbox for each `mine` choice, and for Unsolved and Solved, which replace each other (`ThreadFilterMenu`). On their left, the list's `<h1>` names the category, area and track. Signed-out visitors see Unread, New and the dropdown too. Their choice stays in the browser (`useSignedOutChoice`), and the list shows an empty state that offers to log in and then opens the chosen list. `EmptyThreads` has every empty state.

## Watching

`forum_thread_watches` has a row for each user and thread, with a `watching` flag. Watching is off until the user turns it on, even in threads they start or reply to. A row with `watching: false` means the user muted the thread. `POST` and `DELETE /api/v2/forum/threads/:id/watch` watch and mute a thread (`Forum::Thread::Watch` and `Unwatch`), and both return `{ isWatching }`. The thread page has an eye button after the title, which sends a signed-out visitor to sign in (`ThreadWatchToggle`), and the thread's `viewerState.isWatching` says its state. Nothing else reads the table yet, so there are no notifications.

Users can watch a category too. `forum_category_watches` has a row for each user and category they watch, and stopping deletes the row, because nothing watches a category automatically. `POST` and `DELETE /api/v2/forum/categories/:id/watch` watch and stop watching (`Forum::Category::Watch` and `Unwatch`), and return `{ isWatching }`. The `:id` is the category's key. A category the user can't see is a 404. After the thread list's title is an eye button that watches the category or area, and its tooltip says whether it is watched (`CategoryWatchToggle`, `common/WatchButton`). The list's `categoryViewerState` says its state, and is null for a signed-out visitor and on All threads.

- Watching a top-level category covers all its areas. An area of a watched category has its button on and locked, with the tooltip "You're watching every area of ..." (`categoryViewerState.isWatchingParent`). Someone can also watch one area on its own.
- A muted thread stays muted. If a user mutes a thread in a category they watch, they don't hear about that thread.
- Watching a category doesn't add its threads to the `watching` filter, which lists only watched threads.

## The thread page

Each post is a card. The pages call a resolved thread "solved" and its resolution the "answer", while the code, the API and the `status:resolved` search filter keep the old names. The answer has a green border and a "Marked as the answer" tag. In a solved thread, the original post ends with a box that says who solved it and how the answer starts (`AnswerBox`). If the answer is on another page of the thread, the box only links to it.

A link to another post (`PostLink`) scrolls to it if it is on the page, and loads its page if not. The post is outlined for a moment (`utils/forum/jump-to-post.ts`). A quote made with the Quote button ("@handle wrote:" and a blockquote) is shown as one block with the person's avatar and name. `utils/forum/post-quotes.ts` does this in the browser. It looks for the quoted words in that person's posts on the page, and if it finds them, clicking the quote jumps to the post.

Each code block has a bar with its language and a Copy button (`utils/forum/code-blocks.ts`), and the forum's own syntax colours.

Selecting text in a post shows a toolbar: Quote, Copy Quote, and Share, which copies a link to the post. Each post also has a button that copies its link. Staff and founders have a "Staff" tag beside their name, in place of the flair icon (`RoleTag`).

Beside the thread (`ThreadGlance`) are the numbers of posts, views, likes and people watching, and below them a box. The box has a link to the exercise if the thread is about one, the status, the track if there is no exercise, and a short timeline (who started it, the replies in between, who replied last). The timeline says how many people wrote the replies in between only when all the posts are on one page. Under 960px wide, they are below the posts and the Reply button.

Moderators have a second box below it, with dropdowns for the category, track and exercise. `moderation` has the categories and tracks they offer, and is null for everyone else. It also has Close or Reopen thread and Pin or Unpin thread buttons. Each change goes to `PATCH /api/v2/forum/threads/:id` and the page shows the thread that comes back (`threadChanged`). The exercise dropdown lists the exercises of the thread's track, from `GET /api/v2/forum/tracks/:slug/exercises`. Each dropdown sits under its label at the box's full width.

Every dropdown in the forum is the website's `SingleSelect`, never a native `<select>`: `TrackPicker` for tracks and `ForumSelect` (`components/forum/common/ForumSelect.tsx`) for categories, exercises and other plain lists, with each area indented under its category. `components/forum/common/Fields.module.css` styles them all the same way: they fill their column, cut long names with an ellipsis, are flat and are 40px tall (`compact`).

## The breadcrumb trail

Every page but the thread list starts with a trail of links from the forum's front page to the page above the one being shown (`hooks/forum/use-forum-crumbs.ts`). It leaves out the page itself, because the page's title is just below. A thread about no track ends with General if the reader came from a list filtered by General.

| Page        | Trail                                                |
| ----------- | ---------------------------------------------------- |
| A thread    | Community Forum › category › area › track › exercise |
| A reply     | Community Forum › the thread's title                 |
| Search, new | Community Forum                                      |

On a phone or a small tablet (under 900px) the trail shows only its last link, back to the page above (‹ C#).

## Writes

Creating threads, replying, editing, deleting and marking resolutions all go to the JSON API, as the rest of the website does. The pages don't reload afterwards. Each endpoint returns the resources it created or changed, and the page updates itself from them.

| Write             | Endpoint                                                                                                 | Response                                                                                                                                                                                                                                                                                                                                                                                                                     |
| ----------------- | -------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| New thread        | `POST /api/v2/forum/threads` (`category_id`, `title`, `content_markdown`, `track_slug`, `exercise_slug`) | `{ thread }`, and the client visits the thread                                                                                                                                                                                                                                                                                                                                                                               |
| Sort a thread     | `PATCH /api/v2/forum/threads/:id` (`category_id`, `track_slug`, `exercise_slug`, `closed`, `pinned`)     | `{ thread }`. For moderators only (`forum_moderator_required`). Only the keys in the request change, and a null `track_slug` clears the track and the exercise. `closed` and `pinned` are `true` or `false` (anything else is `forum_invalid_flag`), and they close, reopen, pin and unpin the thread by setting `closed_at` and `pinned_at`. A bot user with the moderator role and an API token can sort threads this way. |
| Watch, mute       | `POST`, `DELETE /api/v2/forum/threads/:id/watch`                                                         | `{ isWatching }`                                                                                                                                                                                                                                                                                                                                                                                                             |
| Watch a category  | `POST`, `DELETE /api/v2/forum/categories/:id/watch`                                                      | `{ isWatching }`                                                                                                                                                                                                                                                                                                                                                                                                             |
| Delete thread     | `DELETE /api/v2/forum/threads/:id`                                                                       | `{ thread }`, and the client visits `thread.category`                                                                                                                                                                                                                                                                                                                                                                        |
| Reply             | `POST /api/v2/forum/threads/:id/posts`                                                                   | `{ post, thread, viewerState }`                                                                                                                                                                                                                                                                                                                                                                                              |
| Edit post         | `PATCH /api/v2/forum/posts/:id`                                                                          | `{ post }`                                                                                                                                                                                                                                                                                                                                                                                                                   |
| Delete post       | `DELETE /api/v2/forum/posts/:id`                                                                         | `{ post, thread }`, with `post` as the placeholder, or `{ thread }` for the opening post, which deletes the thread                                                                                                                                                                                                                                                                                                           |
| Mark resolution   | `PATCH /api/v2/forum/threads/:id/resolution` (`post_id`)                                                 | `{ thread, posts }`                                                                                                                                                                                                                                                                                                                                                                                                          |
| Unmark resolution | `DELETE /api/v2/forum/threads/:id/resolution`                                                            | `{ thread, posts }`                                                                                                                                                                                                                                                                                                                                                                                                          |

Posts are serialized for the signed-in user, so a deleted post is the same placeholder that the thread page shows. `posts` in a resolution response are the posts whose `isResolution` changed. `viewerState` in a reply has the new post in `editablePostIds` and `deletablePostIds`. Each write keeps the permission, onboarding, audience, closed-thread and deleted-content checks of the page it came from.

Failures use the API's normal error JSON. A validation failure is a 400 with `error.errors`, a list of messages for each field. A refused action has an error `type` such as `forum_thread_closed` and its `message`. A rate limit is a bare 429. `ForumRequestError` in `utils/forum/api.ts` carries the message to show.

Each user's writes are limited with `rate_limit_for_user` in the API controllers. `config/initializers/rack_attack.rb` raises the per-IP limit of the delete and resolution endpoints to 10 a minute. The other writes use its default of 5.

### Updating the thread page

`hooks/forum/thread-page-updates.ts` makes every change to the thread page's props after a write. A component calls the API and then one named update, and never changes props itself. Each update is made in one step with `router.replace`, using the props the page has at that moment. If the browser has moved to another page by then, it changes nothing.

- `postAdded` adds the reply to the page, replaces the thread (counts, last poster), adds the post to the writer's `editablePostIds` and `deletablePostIds`, and sets `postNumber` so the page scrolls to it. It changes the URL to the post's URL in the history entry Inertia manages, without a request, so Back and Forward still work. It clears the page's `replyDraft`, because the server deletes the draft. If the reader isn't on the thread's last page, or that page is full (`posts.meta.perPage`), it visits the post's URL instead.
- `postChanged` replaces the edited post.
- `postDeleted` replaces the post with its placeholder, replaces the thread (counts, last poster, resolution), and takes the post out of `editablePostIds` and `deletablePostIds`.
- `resolutionChanged` replaces the thread and the posts whose flag changed.
- `threadChanged` replaces the thread after a moderator changed its category, track or exercise.
- `watchChanged` sets `viewerState.isWatching`. `postAdded` sets it too, from the reply's `viewerState`.
- `likeChanged` sets the post's likes, the thread's total and whether the user likes the post.
- `postReported` replaces a flagged post with the message that a moderator is checking it.
- `threadDeleted` visits the thread's category.

The thread's `lastReadPostNumber` is not on the page. The server marks the writer's new reply as read.

## Who can see and do what

- Anyone can read the forum, and so can users who haven't onboarded. `Forum::BaseController` skips both checks, and a controller that needs a user calls `authenticate_user!` and `ensure_onboarded!`. Both are the application's own, so a sign-in redirect, a 404 or a rate limit is an ordinary response. If an Inertia visit gets one, the browser loads the visited URL as a normal page (`inertia/page-load-fallback.ts`).
- `Forum.moderator?` decides who counts as a forum moderator: a user with the website's `moderator` role (admins count too). Moderators can see deleted content, the Moderators area and Bootcamp. They can't see the Maintainer admins area unless they are also maintainer admins. They can edit and delete anyone's posts and threads in the categories they can see, reply and edit in closed threads, and mark any thread's resolution.
- A moderator's edit of someone else's post makes a revision that records the moderator as the editor, so the edit history shows who made each edit. `viewerState` has `editablePostIds` (every post, for a moderator), `deletablePostIds`, `canMarkResolution` and `canReply`.
- `viewer` is shared with every page: the signed-in user (`handle`, `isOnboarded`, `isModerator`), or null. Read it with `useViewer()`. A page's other per-user props (`threadStates`, `viewerState`) are empty or null for a signed-out visitor.
- A link that opens a composer only does so for a user who can post. Anyone else follows the link, and the page sends them to sign in or to onboarding. A signed-out visitor who presses Like goes to `/users/sign_in?auth_return_to=` and comes back.

## Moderation

The forum uses the website's moderation, as mentoring and solution comments do. `Forum::Post` includes `Moderatable`, and the forum makes two kinds of call into it: `Moderation::Moderate` when a post is written or edited, and `Moderation::ReportContent` when someone flags one. The moderation pages show forum posts as "Forum post", with a link to the post in its thread.

- **Writing.** `Forum::Post::Create` (and so `Forum::Thread::Create`) and `Forum::Post::Update` call `Moderation::Moderate` after saving. New posts start as unclassified (the column's default). An untrusted author's post becomes unchecked (presume unsafe) and is hidden from others while Jev checks it. A maturing author's post shows while Jev checks it. A trusted author's post is skipped. Jev checks a thread's title with its opening post. `bin/rails forum:seed_dev` marks its sample posts as skipped.
- **Flagging.** Each post has a Flag button (`post/FlagButton.tsx`), which opens `post/FlagModal.tsx` and sends the reason to `POST /api/v2/forum/posts/:id/report`. `Moderation::ReportContent` decides who can report and applies the daily limit, and the author's trust level decides what happens: a trusted author's post stays visible and a moderator gets a review item, a maturing author's post is flagged, and an untrusted author goes into purgatory. The response has the post as the reporter now sees it, and the page shows that (`postReported`). `viewerState.canReport` is `User#can_report?`, and `viewerState.reportedPostIds` lists the posts the user has reported (`Moderation::RetrieveReportedIds`), whose flag is red. A report can't be taken back.
- **What others see.** `Moderatable#moderation_visibility_for` decides, and the author's state wins over the post's. A post waiting for Jev (unclassified or unchecked, presume unsafe) is missing from the thread for everyone but its author and moderators (`Forum::Post.listed_for`). A flagged post, or any post by an author in purgatory, is a placeholder with `is_being_checked`. If the post is flagged, the placeholder also has `is_flagged`, and the page shows "This is a post being checked". Otherwise it shows "This post is pending moderation" (`post/HiddenPostPlaceholder.tsx`). A rejected post is deleted (`Forum::Post#moderation_status_changed!` calls `Forum::Post::Delete`), and a disabled author's posts are placeholders marked as deleted.
- **What authors and moderators see.** They get the post with `moderation` (its state, and for moderators the review item of a flagged post), and `post/PostModerationNote.tsx` says why others don't see it as normal. On a flagged post, the author sees "This post is being checked by moderators", and moderators see "This post needs checking" with three buttons, which use the moderation pages' API. Approve approves the post. Delete asks the moderator to confirm, then rejects it, which deletes the post (or the thread, if it is the opening post). Disable user asks the moderator to confirm, then disables the author (`POST /api/v2/moderation/users/:handle/disable`, the same as Disable User on the moderation pages). Disabling a user stops them signing in, shows all their posts to others as deleted, and holds their posts' review items until a moderator enables them again. Nobody can like, quote, reply to, flag or mark as the answer a post that others don't see as normal (`Forum::Post#shown_to_others?`), and nobody can edit a flagged post.
- **Threads.** A thread follows its opening post and its author. `Forum::Thread.visible_to` hides a thread from everyone but its author and moderators while its opening post waits for Jev, if its author is disabled, or if its author was in purgatory when they started it (`Forum::Thread.hidden_from_others_sql`). Threads started before their author went into purgatory stay, with their posts pending moderation. `Forum::Thread.listed_for` also leaves out threads with a flagged opening post, and every list, search and count uses it (`Forum::Thread.listed` for the cached category counts). If others see the opening post as pending moderation, lists show the thread with no author.
- **Search.** Only the posts the person searching can read are searched (`Forum::Post.readable_by_sql`).
- **Counts.** Posts waiting for moderation count as normal in `posts_count`, `last_posted_at` and `last_post_user`. Disabling an author, or enabling them again, works out the counts of every thread they posted in again (`Forum::Thread::UpdateCounts`, through `Forum::Post.moderation_author_status_changed!`).
- **Trust levels.** `Moderation::TrustLevel` counts a user's forum posts that are not deleted and that others can see.
- **Notifications.** The forum sends no notifications yet. When it does, they go through `User::Notification::Create` and wait for moderation as mentoring's do.

## Deleting posts and threads

Deleting works as it does on Discourse. Deleting sets `deleted_at`, which is never cleared, and keeps the row. Use the `not_deleted` scope, `Forum::Thread#visible_to?` and `Forum::Post#content_visible_to?`. There is no `default_scope`.

- **Replies.** Authors can delete their own replies at any time, in closed threads too. Moderators can delete anyone's reply. A deleted reply stays in its place for everyone, as "This post was deleted by its author". For everyone but moderators, the author included, the server sends no content, author, likes or actions for it, and its edit history is a 404. Moderators see what it said, marked as deleted. Nobody can edit, like, reply to or mark as the resolution a deleted post, but replies to it still link to its placeholder.
- **Threads.** Authors can delete their own thread while nobody else has replied: it has no posts by other users that aren't deleted. Moderators can delete any thread. Deleting the opening post deletes the thread, so the same rule applies, and the Delete action is hidden when it isn't allowed. A deleted thread is a 404 for everyone but moderators, its author included, and the author goes to its category after deleting it. Moderators see it with a notice, and nobody can reply in it. It is in no list, search or count, for anyone.
- **Counts.** `posts_count` and unread markers count only the posts that aren't deleted, so a placeholder never makes a thread look unread. Post numbers are never reused, so new posts take the number after `Forum::Thread#last_post_number`, which includes deleted posts, and unread counts compare post numbers with the reading.
- `Forum::Post::Delete` takes the post off the thread's `posts_count` and `likes_count`, moves `last_posted_at` and `last_post_user` back to the latest post shown (`Forum::Thread::UpdateLastPost`), and unmarks it if it was the resolution. A deleted thread drops out of its category's `threads_count`.
- Cloudflare can keep serving a signed-out visitor's copy of a thread for up to ten minutes after something in it is deleted (see Caching).

## Head tags

Every page renders `<PageHead meta={meta} />`. `Inertia::Page` builds `meta`. Each forum page object names itself with `heading`, and `Inertia::Forum::Page` makes the title from it, followed by " | Exercism". The thread list sets its own description, which names the track and exercise of their lists, and the other pages get the site's default. The canonical URL is the page's path without its query string, so `?page=`, `?order=` and the other filters don't make duplicates, and each category's, track's and exercise's list has its own. A thread page also has its breadcrumbs as a schema.org `BreadcrumbList` (`Inertia::Forum::Thread#structured_data`), which `PageHead` writes into a JSON-LD script tag. A page object defines `structured_data` to add one. A thread's canonical URL leaves out the post number. Search has no canonical URL, because its URLs hold whatever a visitor typed.

## Caching

Signed-out page loads of the thread list and the thread pages are cached by Cloudflare for ten minutes. Nothing purges them. Search isn't cached, because its URLs hold whatever a visitor typed, and because some categories are for one group of users, so the results depend on who is searching. An Inertia request gets JSON from the same URL as the page, and Cloudflare can't tell the two apart, so `InertiaConcern` makes every Inertia response `private, no-store`.

Because the HTML is cached, `ThreadViewBeacon` tells the server when someone views a thread. The server counts only signed-out visitors there. A signed-in visitor's view is counted when `ReadingTracker` saves how far they have read.

## Props and the API

A partial reload (`router.reload({ only })`) names props as the page object gives them, in snake_case (`new_thread`, `reply_draft`, `thread_states`). The server picks the props first and camelCases their keys after. `utils/forum/partial-reloads.ts` holds the lists that pages reuse.

`utils/forum/api.ts` sends snake_case bodies and returns camelCase results. `sendRequest` camelCases the response with `humps`, and Inertia's prop transformer (`config/initializers/inertia_rails.rb`) spells keys the same way (`contentHtml`), so a post has the same keys whether it came from a page or from the API.

## JSON endpoints

Besides the writes, other things aren't a page visit, so they have endpoints under `/api/v2/forum`: likes, saving and deleting drafts, uploads, the markdown preview, mention autocomplete, revisions, the reading position and the view beacon. `app/javascript/utils/forum/api.ts` has one function for each.

These endpoints need a signed-in user, apart from two. Anyone who can read a post can read its edit history (`GET /api/v2/forum/posts/:id/revisions`), signed out included, as on Discourse. The view beacon counts signed-out visitors. Both return a 404 for threads in categories the user can't see, and for deleted posts and threads to everyone but moderators. Like every forum endpoint, they are never cached.

A post with earlier versions shows "Edited" and when, from its `edited_at`, with the exact time on hover. Clicking it opens `PostRevisionsModal`, which steps through the edits with the two versions side by side, or one above the other on a phone.

## The automation account's API

Exercism's own automation (a watcher that polls the forum every 3 minutes, and the translation scripts) works through the JSON API as the website's system user (user 1, `exercism-agent`). It is an onboarded user with the `moderator` role, and it uses a Bearer `User::AuthToken`. People can mention it like any other user. Everything on this page's writes is open to it. These endpoints are the ones that only the automation needs.

### Reading

All of the reads need a signed-in user, and none needs an onboarded one. Each applies the same visibility rules as the pages through the scopes `Forum::Thread.visible_to(user)` and `Forum::Post.visible_to(user)` and `Forum::Category.visible_to(user)`: a category with an audience is a 404 or missing for everyone outside it, deleted threads are a 404 or missing for everyone but moderators, and a deleted post is a placeholder for everyone but moderators (see "Deleting posts and threads"). Like every forum endpoint, they are never cached.

| What       | Endpoint                                                                                 | Response                                                              |
| ---------- | ---------------------------------------------------------------------------------------- | --------------------------------------------------------------------- |
| New posts  | `GET /api/v2/forum/posts?since=<post id>&limit=<up to 100>&edited_since=<ISO 8601 time>` | `{ posts, meta: { next_since, has_more } }`                           |
| One thread | `GET /api/v2/forum/threads/:id?page=&per_page=<up to 100>`                               | `{ thread, posts, meta: { current_page, total_count, total_pages } }` |
| Categories | `GET /api/v2/forum/categories`                                                           | `{ categories }`, the tree that `Forum::SerializeCategories` makes    |

Each post in `posts` is a `Forum::SerializePost` (`id`, `thread_id`, `number`, `author`, `reply_to_post_number`, `content_markdown`, `content_html`, `likes_count`, `revisions_count`, `is_resolution`, `created_at`, `edited_at`, `is_deleted`) with a `thread` added (`Forum::SerializeFeedPost`): its `id`, `title`, `slug`, `category` (with its `parent`), `track_slug`, `exercise_slug`, `is_closed`, `is_pinned`, `is_deleted` and `url`.

The posts feed gives posts with an id greater than `since` (0 if it is missing), oldest first, at most `limit` of them (100 at most). To read on, the caller passes `meta.next_since`, the id of the last post returned, as the next `since`. When there is nothing new, `posts` is empty and `next_since` is the `since` that was sent. `has_more` says whether another page follows.

Edits show up in the feed's `edited_at`. `edited_since` limits the feed to posts edited after a time, and it pages with the same `since` cursor, so the watcher can keep its own `since` and ask `?edited_since=<last poll time>` as well. A deleted post only shows in the feed under its own id, so the watcher notices a deletion when it rereads the thread.

The thread's `posts` come in post number order, in the same shape as the feed.

### Searching

`GET /api/v2/forum/search?q=&after=&before=&category=&track=&page=&per_page=<up to 50>` runs the page's search (`Forum::Thread::Search`), and reads `q` with the same filters (see "Search syntax") and returns `{ results, meta: { current_page, total_count, total_pages } }`. Each result is the post that best matched the query, in the shape of the posts feed (the thread is in `thread`). Like the page, it never searches deleted threads and posts, moderators included. It searches only the categories the user can see, and a `category` the user can't see is a 404. `category` is a category path such as `programming/ruby`, and `track` is a track slug. A category or track that doesn't exist is a 404.

`after` and `before` are dates written YYYY-MM-DD (anything else is `forum_invalid_date`, and the search page ignores it), in UTC. `after` is the start of that day and `before` is the start of that day too, so the search includes the `after` day and stops before the `before` day (`before=2026-12-05` ends at the end of 4 December). They keep the posts written in that period, and the threads whose title matches and which were started in it. A thread whose opening post is older still matches on a later post in the period, and the result is that later post. The search page has no separate `after` and `before`: it takes them in `q` (`after:2026-12-01`), and the API's two parameters narrow whatever `q` says.

Search uses Postgres full-text search. `forum_threads` and `forum_posts` each have a stored generated column, `search_vector`, built from the title and from `content_markdown` with the `english` configuration (`Forum::SEARCH_CONFIG`), and a GIN index on it. Postgres keeps the columns up to date, so nothing in Rails writes them, and both models list `search_vector` in `ignored_columns` so that no query loads it. `Forum::Thread::Search` reads the query with `websearch_to_tsquery`, so every word must be present, `"a phrase"` must appear as written, `or` allows either word and `-word` leaves out a match. The words can be left out when there are filters. A negated word only counts within the text it is in, so `-word` in the title leaves out a title that has it, and a thread can still match through a post. A thread's score is the `ts_rank` of its title, counted twice, plus the `ts_rank` of each matching post. `Forum::Thread::RetrieveSearchMatches` picks the post with the highest rank in each thread for the snippet.

The `english` configuration stems words, so "locks" finds "lock", and it drops only English filler words such as "the", "how" and "to". It keeps the names of languages such as "go", "c", "r" and "d". A query made only of filler words has an empty query and finds nothing. `simple` would keep the filler words, but then a query such as "how to loop in go" would only match threads that contain every one of those words, and "loops" would not find "loop". To change the configuration, a migration drops and re-adds both columns, which rebuilds their indexes.

### Looking after threads

`PATCH /api/v2/forum/threads/:id` is for moderators only (see "Writes"). With `closed: true` it closes the thread, so that only moderators can reply or edit in it, and `closed: false` reopens it. With `pinned: true` it pins the thread, which then sorts first in every list that it is in, and `pinned: false` unpins it. It does not change the other keys, and closing or pinning a thread that already is leaves its time alone. The same endpoint sorts a thread (`category_id`, `track_slug`, `exercise_slug`).

### Rate limits

Moderators have none of the forum's own limits. `API::Forum::BaseController` skips the named `rate_limit_for_user` limits (threads, posts, edits, deletes, uploads and the rest) for them, and the Rack::Attack throttle on the forum's non-GET routes skips them (`Rack::Attack::Request#forum_moderator?`, which looks up the Bearer token's user for forum routes only). The reason is that moderators are trusted, and the automation account is one of them. A translation round replies to many threads at once. The site-wide limit of 60 requests a minute for each user (`UserRateLimitConcern`) and the throttles outside the forum still apply to moderators. The watcher polls once every 3 minutes, so it is far under them.

## The layout

Every forum page and component must work at phone, tablet and desktop widths. Check new UI at each width before it ships: nothing may overflow the screen, and side-by-side layouts stack on a phone.

The forum has its own palette in the light themes. `layout/ForumTheme.module.css` sets it by replacing some of the website's colour variables inside the layout and the composer modal. The dark themes keep the website's colours.

Every page sets `layout = ForumLayout`, a function declaration, as "Inertia pages" in `AGENTS.md` requires. Inertia keeps `ForumLayout` mounted between pages. It holds the reply dock, the new-thread modal and the toasts.

## Footnotes

`Forum::Post::ScrubHTML` drops every `id`, except on footnote elements: the `fn-*` id on a note's `<li>` and the `fnref-*` id on a reference's `<a>`. Those ids, and the `#fn-*` and `#fnref-*` links to them, get the prefix `user-content-`, so a post can't take an id that the page uses itself.

## Images from other sites

A post can take an image from another site (`![](https://elsewhere/x.png)` or an `<img src>`). Until we have a copy, the post shows that image as a link, so the reader's browser never calls the other site (`Forum::Post::LinkRemoteImages`, run by `RenderMarkdown`). After a post is created or edited, `Forum::Post::CopyRemoteImages` runs in a Sidekiq job on the `background` queue. It downloads each image (up to 10 a post) with `Forum::Upload::FetchRemoteImage`, saves it with `Forum::Upload::Create` (so SVGs become PNGs and the usual size and type limits apply), and rewrites the post's markdown and HTML to the upload's URL. The rewrite makes no revision and leaves `edited_at` alone. If an image can't be copied, the markdown keeps the original address and the post keeps showing a link.

`FetchRemoteImage` guards against server-side request forgery. It allows only http and https on ports 80 and 443. It resolves the host and refuses any address that isn't public (private, loopback, link-local such as the cloud metadata address, shared, multicast and reserved ranges, and IPv4 addresses written inside IPv6). It connects to the address it checked, and applies the same checks to each of at most 3 redirects. It has timeouts, a size cap while the body streams in, and a content type check.

## The composer

`components/forum/composer/Composer.tsx` writes new threads, replies and edits. Its `target` says which.

Every composer has the same editor. The preview is in the editor's box (`EditorBox`), beside the text or behind Markdown and Preview tabs, and the line between them can be dragged. Both choices are kept in `localStorage`. A screen under 960px always has the tabs.

- **Replies** open in `ReplyDock`, docked to the bottom of the screen, when someone clicks Reply. Its footer links to the mentoring docs' Markdown guide, and Cancel closes it and keeps the draft. It stays open across forum pages, and its height is kept in `localStorage`. `hooks/forum/use-reply-dock.ts` holds which thread and post it replies to, and loads the draft with a partial reload of the thread page's optional `replyDraft` prop. After a reply, the page adds the post itself (see "Updating the thread page") and scrolls to it.
- **New threads** open in a full-screen modal over the current page, without changing the URL. `hooks/forum/use-new-thread-modal.ts` loads the categories, tracks and draft with a partial reload of the optional `newThread` prop, which every forum page has.
- **Edits** open in the same dock from the post's Edit button, and have no draft. Closing the dock, or opening it for another post, asks before it discards changes.
- **Track and exercise** pickers are optional. The exercise picker lists the exercises of the chosen track, which `hooks/forum/use-track-exercises.ts` fetches once for each track, and choosing another track clears the exercise. `/forum/new?track=<slug>&exercise=<slug>` prefills both, so that a track's or an exercise's page can link to a new thread about it. A slug that isn't offered is ignored. A draft keeps the slugs.
- **As a page**, at the reply URL, for a direct visit or a link opened in a new tab. `/forum/new` goes to the thread list and opens the new-thread modal over it.

`useDraft` saves what is typed a second after typing stops, and sends any unsaved change when the page closes. Publishing deletes the draft on the server.

`MarkdownEditor` loads the editor (`CodeMirrorEditor`) as its own chunk the first time a composer opens, so forum pages load without CodeMirror. Pointing at or focusing a Reply or New thread link starts the load early (`preloadMarkdownEditor`). Until it arrives, the composer shows the editor's frame with the text in it, and if the chunk can't load it offers to try again. The editor is CodeMirror 6 (the website's code editor uses it too) with `@codemirror/lang-markdown`, so the author sees markdown highlighted as they write it: bold text is bold and the markers are dimmed (`composer/markdown-highlight.ts`). It has undo and redo, image uploads (paste, drop or the Image button), @mention autocomplete, and Enter carries a list or quote on. Its toolbar (`EditorToolbar`) is a row of icons. A button shows as pressed while the cursor is inside its format, and clicking a pressed button removes that format from around the cursor, wherever the cursor is inside it, so the pressed state and the click always agree. Bold, italic, inline code, links and code blocks are found in CodeMirror's syntax tree (`removeFormat` in `CodeMirrorEditor`): removing a link keeps its text and drops the URL, and removing a code block keeps the code. The parser sees `<details>` and `</details>` as separate HTML blocks, so `findDetailsBlock` pairs the tags in the text, and turning Details off keeps the summary and body as paragraphs, dropping the untouched placeholders. Quote and List remove their prefix when every selected line has it. So clicking any button twice gives back the text it started with. Bold, italic, code and links leave any spaces at the ends of the selection outside their markers (`trimSelection`), because markdown doesn't close `**` after a space, and a double-click or a drag often takes in the space after a word. The text operations are pure functions in `utils/forum/markdown-editing.ts`, and the editor applies each result as one CodeMirror change, so it can be undone. `MarkdownPreview` renders in the browser on every keystroke (`utils/forum/render-preview.ts`, with `marked`), so it keeps up with typing. That render follows the server's options and scrub: GitHub-flavoured markdown with no hard breaks, headings one level down, the same allowed elements and attributes, and other sites' images as links. It can't look up users, so after a one-second pause the server's render (`POST /api/v2/forum/markdown/preview`) replaces it, with @mentions linked and footnotes, and the preview matches the saved post. A failed request leaves the browser's render. The renderer is its own chunk, loaded with the editor.

Uploads can be PNG, JPEG, GIF, WebP or SVG. An SVG can hold script, so `Forum::Upload::Create` turns every SVG into a PNG and stores only the PNG. It treats a file as an SVG if its type or name says so, or if its content starts with `<`. `Forum::Upload::ConvertSVG` does the conversion by running `rsvg-convert` as a child process, because Active Storage blocks libvips' SVG loader in the Rails process. It passes the SVG on stdin, so librsvg loads only `data:` URLs and ignores every other image or file reference. If the SVG is malformed, or rsvg-convert takes over 10 seconds or makes a PNG over 5MB, the upload fails, and the composer shows the reason. Production installs `rsvg-convert` from `librsvg2-bin`, and on macOS it comes from `brew install librsvg`.

The toolbar's Details button wraps the selection in a collapsible `<details>` block. Its Date button inserts a `<time datetime>` in UTC, with readable UTC text inside (`utils/forum/local-time.ts`). `Forum::Post::ScrubHTML` keeps the `datetime` if it is a valid ISO 8601 date or date-time. The server renders the UTC text, and `MarkdownContent` rewrites it in the reader's locale and time zone in an effect, after hydration.

## Development data

`bin/rails forum:seed_dev` replaces the forum's development data with sample threads in the fixed categories. They are about tracks and exercises that `db:seed` makes, so every filter shows something, and some are watched or muted by iHiD.

### Search syntax

The search box, the search page's `q` and the JSON search's `q` all take words and filters in one string. `Forum::Thread::ParseSearchQuery` turns the string into a `Forum::SearchQuery` (the words, and the filters as typed). `Forum::Thread::Search` looks up the users, categories and tracks and runs it. Filter names and values ignore case. A value can be in quotes (`user:"alice"`), and a list is separated by commas (`track:ruby,go` means either). A filter that isn't known, or has a value that can't be read (`status:later`, `min_posts:many`), stays in the words. Different filters all have to match.

| Filter                                                            | Finds                                                                                                                                                                                                                                                                             |
| ----------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `@alice`, `user:alice`, `@me`                                     | Threads with a post by that user                                                                                                                                                                                                                                                  |
| `started:@alice`                                                  | Threads that the user started                                                                                                                                                                                                                                                     |
| `#ruby`, `#parent:sub`, `category:parent/sub`                     | A category. A parent category includes its subcategories. A category the user can't see finds nothing                                                                                                                                                                             |
| `track:ruby`, `track:general`                                     | A track, or threads about no track                                                                                                                                                                                                                                                |
| `exercise:two-fer`                                                | An exercise                                                                                                                                                                                                                                                                       |
| `status:open`, `closed`, `resolved`, `unresolved`, `noreplies`    | Thread status (`noreplies` is a thread with only its opening post)                                                                                                                                                                                                                |
| `in:pinned`                                                       | Pinned threads                                                                                                                                                                                                                                                                    |
| `in:title`, `in:first`, `in:replies`                              | Only titles, only opening posts (and titles), or only replies                                                                                                                                                                                                                     |
| `with:images`                                                     | Posts with a markdown image or an `<img>`                                                                                                                                                                                                                                         |
| `min_posts:`, `max_posts:`, `min_views:`, `max_views:`            | Thread counts                                                                                                                                                                                                                                                                     |
| `after:`, `before:`                                               | A year, a month, a day (`2026`, `2026-12`, `2026-12-05`) or a number of days ago (`7`). `after` starts at the beginning of the period and `before` stops at the beginning of it, as in Discourse, so `after:2026` includes all of 2026 and `before:2026` ends on 31 December 2025 |
| `in:likes`, `in:posted`, `in:started`, `in:watching`, `in:unseen` | Threads with a post you liked or wrote, threads you started or watch, or with posts you haven't read. They need a signed-in user and find nothing for anyone else                                                                                                                 |
| `order:latest`, `oldest`, `likes`, `views`, `relevance`           | The order of the results. Relevance is the default, and is the latest activity when there are no words                                                                                                                                                                            |

Filters about posts (a user, `in:replies`, `with:images`, `in:likes`, `in:posted`) mean the search looks at posts and not titles: a thread matches if one post meets all of them and has the words. With no words, filters alone list the threads that meet them, and each result shows the best matching post (the latest one, when there are no words). `in:title` looks at titles only. A search with no words and no filters finds nothing.

### Quick search and the search page

The forum's bar (`QuickSearch`) and the search modal (`SearchModal`) have the same search box (`search/SearchBox.tsx`), which shows its filters as bubbles before the text. In a category's list and on a thread page the bar's box starts with "This category" (`useSearchScope`), and removing that bubble searches all threads. A filter typed in the box, such as `@iHiD`, becomes a bubble at the next space (`takeFilters`), and typing another category replaces "This category". Backspace at the start of the text removes the last bubble. The bar lists no results. Enter or the search button shows them in a modal. There is no search inside one thread. The icon at the end of the box opens a popover with the advanced search's fields (`search/FilterFields.tsx`), which add and remove bubbles. In the modal, the icon opens the same fields in a drawer above the results. Half a second after any change to its text or fields, it searches again.

If the last word starts a filter (`#`, `@` or `track:`), the box waits a quarter of a second and calls `GET /api/v2/forum/search/quick?q=` with that word. The response has `suggestions` for it (`Forum::Thread::SuggestSearchFilters`), and picking one makes it a bubble in place of that word. The endpoint also gives up to five `threads` for other text, which the box doesn't use. Signed-out visitors can use it, and Rack::Attack limits it to 90 calls a minute for each IP address. `GET /api/v2/forum/tracks/:slug/exercises` is also public, for the advanced panel's exercise dropdown, and Rack::Attack limits it to 60 calls a minute for each IP address.

The search page (`SearchForm`) holds the text in its box. "Advanced search" opens a panel (`AdvancedSearch`) with a field for the common filters: category, track, exercise, posted by, status, sort order, dates, minimum posts, and the signed-in person's own threads. The panel reads the filters out of the text and writes them back with `utils/forum/search-query.ts`, so the URL only ever has `q`. The date fields mean what the text means: the "Posted before" field set to 2026-03-15 writes `before:2026-03-15`, which stops at the start of 15 March. A date such as `after:7` stays in the text and leaves the date field empty. "Search tips" lists the filters.
