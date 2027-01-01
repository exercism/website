# The forum

Exercism's forum is at `/forum`. Rails controllers serve its pages as Inertia pages, as described in "Inertia pages" in `AGENTS.md`. Each action renders a page object from `app/inertia/forum/`, which knows the page's React component and works out its props. Inertia is only for these GET page visits. Every write goes from React to the JSON API (see "Writes"). The forum's interface is translated like the rest of the site, and its routes are in `config/routes/website.rb`, so every page also has a locale-prefixed URL such as `/de/forum` (see "Localisation").

Props reach React with camelCase keys (`viewerState`, `threadStates`), so the forum's types in `components/forum/types.ts` use camelCase. This page names props the way React reads them, except where it says otherwise.

## Before we merge

If part of the forum's new design has no functionality behind it yet, it is listed here, and the branch must not be merged until it is built (or its design is taken out). Nothing is listed at the moment.

### Design to come back to

- For iHiD: should "Thread at a glance" show "Track: Ruby" at all? A thread with a track and no exercise shows the track there as a plain "Track:" label and a link (`thread/ThreadGlance.tsx`). Nicole doesn't think it belongs there, and as it stands it looks unfinished beside the box's styled tag, exercise card and timeline. The track also shows after a moderator moves the thread to a category without tracks, such as Off-topic (check 35 in `FORUM_CHECKS.md`, `/forum/t/check-moderator-switches-and-dropdowns/900027`).
- For iHiD: do we want a flair icon for bootcamp members? The credentials chip beside an author's name shows icons for other groups (such as maintainers, mentors and Insiders), but a bootcamper gets only their reputation (check 36 in `FORUM_CHECKS.md`, `check-bootcamper` on `/forum/t/check-bootcamp-thread/900028`).
- For iHiD: for a moderator on Building Exercism (`/forum/building-exercism`), should the area dropdown start on Moderators in place of "All areas"? (Check 37 in `FORUM_CHECKS.md`.)
- For iHiD: on the moderation pages, a person's name links to their public profile, which is "Page not found" for anyone disabled or without a public profile (check 45 in `FORUM_CHECKS.md`: `check-author-to-disable` on `/moderation/users`). A moderator clicking a name will think the page is broken. The proposed fix makes the name a link only when the person has a public profile and isn't disabled, and plain text otherwise.
- For iHiD: in Bugs, problems and questions › Translation, the second dropdown says "Any language" and lists spoken languages (Deutsch, français and so on), where every other area lists programming languages (tracks). Nicole read it as a list of programming languages at first. Should it say something clearer, such as "Any translation language" or "Any spoken language"? (`/forum/support/translation`, on a phone.)
- For iHiD: do you agree with how the forum's dropdowns now behave when the page scrolls? On a phone, an open dropdown (such as the category dropdown on `/forum/programming`) hung over the page as it scrolled, over the site header. Nicole chose to close it when the page scrolls, and every dropdown in the forum now does (`closeOnScroll` on `SingleSelect`, set by `common/ForumSelect.tsx`). Scrolling inside a long list keeps it open. The other approach would keep the list open and move it with the page.
- For iHiD: should the header row of a thread list (Thread, People, Replies, Views, Activity) stick to the top of the window as you scroll, so the numbers on the right keep their labels? On a long list the header scrolls away, and the columns of bare numbers are hard to tell apart (`threads/ThreadList.tsx`, on `/forum`).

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

## Opening the forum and messages

The forum and private messages go to production before they open, so they each have a switch on the admin page at `/admin/site_settings` (`Admin::SiteSettingsController`).
`Site::Settings.forum_enabled?` and `Site::Settings.messages_enabled?` read them from a cached copy of the settings row, which every save clears, so a change takes effect on the next request.
Both are off in production until an admin turns them on.
`Forum.available_to?(user)` and `Conversation.available_to?(user)` say whether someone may use each one: everyone while it is on, and only admins while it is off, so iHiD can check production before launch.

While the forum is off:

- Every forum page (`Forum::BaseController`) and every forum endpoint (`API::Forum::BaseController`), the automation's included, is a 404 for everyone but admins.
  The API checks before authentication, so a signed-out request gets the same 404.
- The sitemap index leaves out the forum's sitemaps, and `/sitemap-forum` and `/sitemap-forum-threads-<page>` are 404s for everyone, because sitemaps are cached for everyone.
- Links into the forum from the rest of the site always go to the new forum, whatever the switch says. The views use `forum_link_url` and `forum_thread_link_url` (`config/routes.rb`), `forum_category_path` and `forum_search_path`. Nothing links to forum.exercism.org, which redirects to the new forum.
  `/r/forum` redirects to `/forum`.
- Forum notifications and their emails go only to admins (`Forum::Post::RetrieveNotifiableUsers`), and the forum's section of the email preferences shows only to them (`SerializeCommunicationPreferences`).
  If the forum closes again before an email goes, `User::Notifications::AboutForum#email_should_send?` stops it.
- The text in `help_pages` (`config/locales/exercises/en.yml`, the HELP.md given with each downloaded exercise) and the welcome email (`config/locales/views/mailers/notifications_mailer.yml`) link to `exercism.org/forum`.

While messages are off, the messages pages (`ConversationsController`) and their API (`API::Conversations::BaseController`) are 404s for everyone but admins, `ConversationsChannel` turns them away, and the profile menu leaves out Messages and its count (`ViewComponents::UserMenu`).

Background jobs and emails carry on as normal, because only admins can make anything that needs them.
The import commands don't look at the switches.

In tests both are on, because `test/test_helper.rb` makes the settings row start with them on.
A test turns one off with `close_forum!` or `close_messages!`.
`db:seed`, `forum:seed_dev` and `messages:seed_dev` turn them on in development.

## Pages

| URL                                                              | Action                           | Page object                 | Component             |
| ---------------------------------------------------------------- | -------------------------------- | --------------------------- | --------------------- |
| `/forum` and `/forum/<category>/...` (see "The thread list")     | `Forum::ThreadsController#index` | `Inertia::Forum::Threads`   | `Forum/Threads/Index` |
| `/forum/search?q=` (one `q`, holding the words and the filters)  | `Forum::SearchController#index`  | `Inertia::Forum::Search`    | `Forum/Search/Index`  |
| `/forum/t/<slug>/<id>` and `/<post number>` (`?unwatch=<token>`) | `Forum::ThreadsController#show`  | `Inertia::Forum::Thread`    | `Forum/Threads/Show`  |
| `/forum/new` (`?category=<key>&track=<slug>&exercise=<slug>`)    | `Forum::ThreadsController#new`   | `Inertia::Forum::NewThread` | `Forum/Threads/New`   |
| `/forum/t/<slug>/<id>/reply` (`?to=<post number>`)               | `Forum::PostsController#new`     | `Inertia::Forum::NewReply`  | `Forum/Posts/New`     |

Each controller finds the records, checks who may see them and sets the caching, then renders its page object. Every page object inherits from `Inertia::Forum::Page`, which gives every page the `viewer` prop and the optional `new_thread` prop (the new-thread composer's data, sent when a page asks for it). The composer pages declare `access :private`, and the others `access :public`.

Every page renders on the server, for every visitor, as every Inertia page does. The composer only works in the browser, so `Forum/Posts/New` renders a spinner on the server and in the browser's first render, then the composer once the page has hydrated (`useHydrated`). `Forum/Threads/New` only shows a spinner while it opens the composer over the thread list. A thread URL with the wrong slug redirects permanently to the right one. A URL with a post number shows the page that holds that post and scrolls to it.

## Categories, tracks and exercises

The forum has a fixed set of categories, in this order: Announcements and behind the scenes, Programming, Bugs, problems and questions (with the subcategories Questions, Translation, Accessibility, Exercises & Content, Account and Other), Building Exercism (with the subcategories Forum, Snippets, Representations, Maintainer admins and Moderators), Off-topic and Bootcamp.
They are defined in code, in the `DEFINITIONS` constant in `Forum::Category`, and there is no table for them, so changing a category needs a deploy. Their names and descriptions are in `config/locales/forum/categories.yml`, so they are translated. A category's list is at `/forum/<slug>`, or `/forum/<parent>/<slug>` for a subcategory (an area), such as `/forum/support/account` (see "The thread list").

Each category has a key that never changes, such as `programming` or `support_translation`, and a subcategory has its own key. `forum_threads`, `forum_drafts` and `forum_category_watches` store the key in a string column called `category`. `Forum::Category::Type` turns the key into a `Forum::Category` when the column is read, so `thread.category.name` works, and a query can name categories or keys: `where(category: [category, *category.subcategories])`. In JSON a category's `id` is its key, and the API's `category_id` params and the new-thread URL's `?category=` take the key. The slug is in the list's URL, so changing a slug breaks links to the list. `Forum::Category.find(key)`, `find_by(key:)` and `from_path("support/translation")` look categories up.
When an area's slug changes, its old slug goes in `old_slugs` in its definition.
`from_path` and the list's URL still find the area by its old slug, and `Forum::ThreadsController` redirects a list URL with the old slug permanently to the current one, keeping the track and the query string.
For example, `/forum/support/content/ruby?order=top` redirects to `/forum/support/exercises-and-content/ruby?order=top`.

`Forum::Category#threads_count` counts the category's own threads, and leaves out its subcategories' threads, so a parent's count never includes an area the viewer can't see. `Forum::Category::RetrieveThreadsCounts` makes one grouped count for every category and caches it for a minute. `Forum::SerializeCategories` reads it once and passes it to each `Forum::SerializeCategory`, so a page reads the cache key once. A thread waiting for moderation is in no count, so a category's count is the same for everyone who can see the category. The counts on the list's cards come from `Forum::Thread::CountUnseenByCategory`, which counts the viewer's unread and new threads in each category, and adds each category's areas to it.

Each category has an audience and three flags.
A subcategory has its own flags as well as its parent's.
A subcategory can set `track_specific: false` to turn off its parent's track filter, as Building Exercism's Forum area does.

- `audience` limits the category to one group of users, and it is a 404 for everyone else. `everyone` is the default. `bootcamp` is for the bootcamp's attendees and mentors (`bootcamp_attendee` and `bootcamp_mentor` on the user's data), as the Discourse groups were, and for moderators. `moderators` is for moderators (`moderator?`, which admins have too). `maintainer_admins` is for maintainer admins (`maintainer_admin?`, which admins have too). Plain maintainers and moderators who aren't maintainer admins can't see the Maintainer admins area. `Forum::DetermineAudiences.(user)` lists the audiences a user belongs to. A subcategory has its own audience, and only the people who can see its parent can see it. To add a group of users, add an audience to `Forum::Category::AUDIENCES` and say in `Forum::DetermineAudiences` who belongs to it.
  The system user (`exercism-agent`) is in every audience (see "Who can see and do what").

The scopes `Forum::Category.visible_to(user)` and `Forum::Thread.visible_to(user)` apply the audiences everywhere: every thread list and its counts (`Forum::Thread::Filter`), the thread page, search, the API, category watches and the categories offered in the composer and to moderators sorting a thread. So a bootcamp member sees Bootcamp threads in All threads and its count, a moderator sees Bootcamp and Moderators threads there too, and a maintainer admin sees Maintainer admins threads. A signed-out visitor sees only the categories for everyone, so the cached copy of a list is the same for every signed-out visitor, and signed-in users' lists are never cached (see Caching).

- `moderators_only_threads` means only moderators start threads in it, and anyone can reply (Announcements). The composer offers only the categories the user can start a thread in, and the API refuses the others with `forum_category_moderators_only`.
- `track_specific` means the list has a track filter for it (Programming, Building Exercism with its areas, and the Exercises & Content area of Bugs, problems and questions).
  Bugs, problems and questions itself and its other areas have no track filter.
- `locale_specific` means the list has a language filter for it (the Translation area).

A thread can name the website's `Track` (`track_id`) and an `Exercise` (`exercise_id`), and both are optional. An exercise must belong to the thread's track, and the track must be active.
A thread in any category can have a track and exercise, such as an announcement of a new track.
Moving a thread to another category keeps its track and exercise.
Only a `track_specific` category's list can be filtered by track, and only there do the composer and the moderators' box offer a track.
A thread with no track is General. There are no free-form tags. Moderators change a thread's category, track and exercise from the thread page, which calls `PATCH /api/v2/forum/threads/:id` (see "Writes").

A Translation thread can name the language it is about, in `forum_threads.locale`, such as `pt-BR`.
The languages are the locales the website is served in, apart from English (`Forum::THREAD_LOCALES`, from `served` in `config/i18n.json`), so a newly served locale is offered as soon as it is deployed.
`Forum.locale_name` names each one by its own name with the English name in brackets, such as "Deutsch (German)", from `Locale::Name`.
A thread in a category that isn't `locale_specific` has no locale, and moving a thread out of Translation clears it.
The API refuses any other locale with `forum_invalid_locale`.
`Forum::SerializeCategory` sends a `locale_specific` category's languages in `locales`, so every dropdown that offers them reads them from the categories it already has.
Each language has a pinned glossary thread, and a pinned thread sorts first in its language's list, because the language's list is the Translation area's list.

## The thread list

`/forum` and `/forum/<category>/...` are one page, `Forum/Threads/Index`. The URL holds every choice, and each choice is an Inertia visit that reloads only the props in `THREAD_LIST_PROPS` (`utils/forum/partial-reloads.ts`). `threadListPath` in `utils/forum/urls.ts` builds the URLs in React, and `forum_category_path(category, track:, exercise:, **query)` (a `direct` route in `config/routes.rb`) builds them in Rails.

The category, area, track and exercise are in the path, so that each track's and exercise's list has its own URL that search engines can index:

| Path                                            | Lists                                                                                                  |
| ----------------------------------------------- | ------------------------------------------------------------------------------------------------------ |
| `/forum/off-topic`                              | A category                                                                                             |
| `/forum/programming/ruby`                       | A category's threads about a track (`track_specific` only)                                             |
| `/forum/programming/ruby/bob`                   | A category's threads about one of the track's exercises                                                |
| `/forum/programming/general`                    | A category's threads about no track                                                                    |
| `/forum/support/translation`                    | An area                                                                                                |
| `/forum/support/exercises-and-content/ruby/bob` | An area's threads about an exercise. The area comes before the track                                   |
| `/forum/building-exercism/ruby`                 | A category with areas, without an area, about a track                                                  |
| `/forum/support/translation/pt-BR`              | A language's Translation threads (`locale_specific` only). The locale is written as in the site's URLs |

`Forum::ResolveListPath` reads the path.
A path that names nothing (an unknown track or exercise, a track in a category not about tracks, a locale outside Translation or one that isn't in `Forum::THREAD_LOCALES`, or too many parts) is a 404.
So `/forum/support/ruby` and `/forum/support/translation/ruby` are 404s.
Each word has one meaning where it stands, so `Forum::RESERVED_CATEGORY_SLUGS` (the forum's own route words: `t`, `search`, `new` and `posts`) can't be a category's slug, and `Forum::RESERVED_TRACK_SLUGS` (`general` and the areas' slugs, old and new) can't be a track's slug. `test/models/forum/reserved_slugs_test.rb` checks the categories and every known track against them, and `Forum::ResolveListPath` reports to Sentry if a request finds a track with a reserved slug. An exercise only ever follows a track, so its slug can't be ambiguous.

The other choices are in the query string:

| Query              | Meaning                                                                                                                                                   |
| ------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `?mine=a,b`        | `started`, `involved` (the user has a post in the thread) and `watching`. With more than one, a thread that matches any of them is listed. Needs sign-in. |
| `?status=resolved` | Or `unresolved`: the threads with or without a resolution. Anyone can use it. The old `solved` and `unsolved` still work.                                 |
| `?order=top`       | Sort by likes and replies. The default is the latest activity.                                                                                            |
| `?filter=unread`   | Or `new`. The personal lists need sign-in.                                                                                                                |
| `?page=`           | The page.                                                                                                                                                 |

The cards on the left are "All threads" and each category, with its description and, for a signed-in user, how many of its threads are unread or new (`Forum::Thread::CountUnseenByCategory`). That count ignores the list's filters. The Unread and New tabs' counts follow them (`Forum::Thread::CountUnseen`). When Bugs, problems and questions is selected, its areas show as a dropdown in its card, and "All areas" is the parent. When the selected category or area is `track_specific`, a track dropdown shows in its card.
When it is `locale_specific` (Translation), a language dropdown ("Any language" and each language) shows there instead (`common/LocalePicker.tsx`). The dropdown doesn't offer General, but `/forum/<category>/general` still works. There is no exercise dropdown, and an exercise's list is reached from its URL or a thread's breadcrumbs. Choosing a category resets the track and exercise, choosing an area keeps them if the area is about tracks, and choosing a track resets the exercise.
Choosing anything other than a language drops the language. Choosing a category keeps `mine`, the status, the order and the personal list. On a phone the cards fold behind a "Categories and filters" button.

Each top-level category has its own colour and icon, set by its slug in `components/forum/categories/category-tone.ts`, and an area takes its parent's. The colour shows on the category's card and as the square before its name on each thread. The light themes' colours are in `layout/ForumTheme.module.css`, and the dark themes use the fallbacks in `categories/CategoryTone.module.css`. A resolved thread has a Resolved tag (`StatusTag`), and the People column has the avatars of who started the thread and who posted last. A pinned thread has a pin before its title. A thread the reader has read to the end, watched or not, has a lighter title (weight 500 in `textColor6`), so threads with something new stand out without a count. The title follows the forum's reading, not the browser's visited links. A thread row shows its track as a label with its icon, and shows nothing for a thread with no track.

Every page but the search page has the search box and the Start new thread button in the breadcrumbs' row (`ForumActions`). On the thread list, the row has the name "Community Forum" in place of the trail. On a list of one category the button starts the thread in that category and track, unless only moderators can start threads there.

`Forum::Thread::Filter` makes the query for all the filters, `Retrieve` orders and pages it, and `CountUnseen` and `CountUnseenByCategory` count. A signed-out visitor's list has no `mine` or personal list, so it is public and cached.

The cards and the tabs both count the user's unread and new threads.
The page counts them once for each category (`Forum::Thread::CountUnseenPerCategory`), and the cards add those counts up.
If the list has no filter beyond its category, the tabs add them up too, and otherwise `CountUnseen` counts the list itself.

A thread is unread if the user watches it and it has a post after the last one they read (`Forum::Thread.unread_for`).
A thread the user has opened but doesn't watch, or has muted, keeps its reading, so its row still opens at the first post after it (`hasNewerPosts`), but it isn't in Unread, in the counts, or marked with a number.
A thread is new if it was started in the last 14 days (`Forum::NEW_THREAD_PERIOD`) and the user has never opened it, watched or not, as on Discourse.
The unread and new threads never overlap, because an unread thread has a reading.
A reader can have read thousands of threads, so the unread counts start from the threads they watch, and compare each reading with the thread's `last_visible_post_number`, the number of the last post everyone sees, without looking through the posts (`Forum::Thread.newer_than_reading_sql`).
Readings are indexed on `(thread_id, user_id)` as well as `(user_id, thread_id)`. They are mostly written in thread order, so Postgres can choose to find each reading through the thread's index, and with the user in that index the lookup still reads only the one reading, and not every reader's.
On the imported data, the count takes a few milliseconds for a reader with about 6,000 readings, and under 20ms even with 2,000 watches.

Above the list, on the right, are the Latest, Top, Unread and New tabs, and a "Filter" dropdown with a checkbox for each `mine` choice, and for Unresolved and Resolved, which replace each other (`ThreadFilterMenu`). On their left, the list's `<h1>` names the category, area and track. Signed-out visitors see Unread, New and the dropdown too. Their choice stays in the browser (`useSignedOutChoice`), and the list shows an empty state that offers to log in and then opens the chosen list. `EmptyThreads` has every empty state.

For a signed-in user, each choice in the dropdown shows how many threads the list would have if only that choice changed. Each `mine` choice is counted on its own with the status kept, and each status with the `mine` choices kept (`Forum::Thread::CountFilterChoices`). The dropdown fetches the counts when it opens, from `GET /api/v2/forum/threads/filter_counts?list=<the list's URL>`, so the list's own load doesn't pay for them. It keeps each list's counts while the page is open. Signed-out visitors' choices have no counts.

Each row's People column shows up to five avatars, as on Discourse: the starter first, then the people who posted most (ties go to whoever posted first), with the last poster last. `Forum::Thread::UpdatePosters` works them out and stores their ids in `forum_threads.participant_ids`, so the list loads every row's users in one query (`Forum::Thread::RetrieveParticipants`).
Every reader sees the same People column, so it names only the authors of posts that everyone sees as normal (`Forum::Post.shown_to_others`).
If a reply is waiting for Jev or flagged, or its author is in purgatory, its author is left out, so the column doesn't tell anyone that something is being checked.
The starter is left out too while others see the opening post as being checked.
Creating a post, deleting one, deciding on one for moderation, and its author going into or out of purgatory or being disabled defer it (`Forum::Thread#update_posters_later`). The job waits for any open transaction to commit, and the People column lags by the job's delay. `bin/rails forum:update_posters` works it out for every thread.
The thread's last post (`last_posted_at` and `last_post_user`) sets the list's order, the Activity column and the end of "Thread at a glance", so it doesn't wait for the job, which can be hours late when Sidekiq is busy. Creating a post makes the new post the last post, under the thread's lock. When a post is deleted, moved or moderated, `Forum::Thread::UpdateCounts` works the last post out again from the posts that are shown (`Forum::Post.shown`), with one query on the thread's posts (`Forum::Thread::UpdateLastPost`). The job works it out again too.
On a phone (under 720px), a row shows only its title and its tags (`threads/ThreadRow.tsx`), with no line of who started it, the counts or the last activity.

## Watching

`forum_thread_watches` has a row for each user and thread, with a `watching` flag. Starting a thread or replying to it makes the writer watch it (`Forum::Thread::AutoWatch`, called by `Forum::Post::Create`). A row with `watching: false` means the user muted the thread, and writing in a muted thread leaves it muted. The reply's response has the writer's `viewerState`, so the thread's eye button and watchers count update after a reply. `POST` and `DELETE /api/v2/forum/threads/:id/watch` watch and mute a thread (`Forum::Thread::Watch` and `Unwatch`), and both return `{ isWatching, watchersCount }`. The thread page has an eye button after the title, which sends a signed-out visitor to sign in (`ThreadWatchToggle`) and confirms each change with a toast once it has saved, and the thread's `viewerState.isWatching` says its state.
Only the threads someone watches can be unread for them (see "The thread list"). The thread's `watchersCount` counts the people watching it (not those who muted it), and the thread page shows it in `ThreadNumbers`. It is stored in the thread's `watchers_count` column. `Forum::ThreadWatch` updates it after it is created, destroyed, or changed between watching and muted, and the code that deletes or writes watches in bulk (`Forum::ResetUser`, `ImportTopicUsers`) calls `Forum::Thread::UpdateWatchersCount` itself.

Users can watch a category too, to hear about each new thread in it (like Discourse's "watching first post"). They don't hear about the replies unless they watch the thread as well. `forum_category_watches` has a row for each list they watch, and stopping deletes the row, because nothing watches a category automatically. `POST` and `DELETE /api/v2/forum/categories/:id/watch` watch and stop watching (`Forum::Category::Watch` and `Unwatch`), and return `{ isWatching }`. The `:id` is the category's key. With a `track_slug` (a track's slug, or `general`), a `track_slug` and an `exercise_slug`, or a `locale`, they act on that part of the category only. A category the user can't see, or a list that doesn't exist, is a 404. After the thread list's title is an eye button that watches exactly the list in the title, and its tooltip says what a click does, such as "Watch “Building Exercism › Rust”" or "Unwatch “Building Exercism › Rust”" (`CategoryWatchToggle`, `common/WatchButton`). A toast confirms each change once it has saved. The button, its toast, the Unwatch modal and the email name what is watched as the title does, and never call it a category, an area or a list. The list's `categoryViewerState` says its state, and is null for a signed-out visitor and on All threads.

- A watch can be on a whole category, or only on its threads about a track, an exercise, no track (General) or a language. The row's `track_id`, `exercise_id`, `locale` and `general` hold that filter (`Forum::CategoryWatch#filter`), and a watch on a whole category has none of them. The unique index on the user, the category and the filter uses `NULLS NOT DISTINCT`, so nobody has two watches on the same list. The list's `mine`, status and personal filters aren't part of a watch.
- Watching a list covers every narrower list inside it: a top-level category covers all its areas, a category covers its tracks' lists, and a track's list covers its exercises' lists. A list inside a watched one has its button on and locked, with the tooltip "You're watching all of “...”", which names the widest list they watch (`categoryViewerState.watchingWithin`). Someone can also watch one area or track on its own.
- If someone watches both a list and a narrower one inside it, stopping one leaves the other.
- A muted thread stays muted. If a user mutes a thread, they hear nothing more about it, even when someone mentions them in it.
- Watching a category doesn't add its threads to the `watching` filter, which lists only watched threads.

### Notifications and emails

The forum sends three kinds of notification. Each one shows in the dropdown and is emailed by `NotificationsMailer` after the usual delay, unless the person reads it first. Each kind has its own email preference, shown under Forum on the communication preferences page and in the email's footer.

| Kind                                 | Who gets it                                                           | Notification                                                      | Dropdown and email                                               | Preference                            |
| ------------------------------------ | --------------------------------------------------------------------- | ----------------------------------------------------------------- | ---------------------------------------------------------------- | ------------------------------------- |
| A new thread in a category you watch | People who watch a list that shows the thread (see below)             | `User::Notifications::ForumThreadNotification` (`forum_thread`)   | "alice started a new thread titled “Loops in Ruby” in Questions" | `email_on_forum_thread_notification`  |
| A new post in a thread you watch     | People who watch the thread                                           | `User::Notifications::ForumPostNotification` (`forum_post`)       | "alice posted in “Loops in Ruby”"                                | `email_on_forum_post_notification`    |
| A post that mentions you             | Everyone @mentioned in the post, whether or not they watch the thread | `User::Notifications::ForumMentionNotification` (`forum_mention`) | "alice mentioned you in “Loops in Ruby”"                         | `email_on_forum_mention_notification` |

After each new post, `Forum::Post::Create` defers `Forum::Post::Notify`, which runs `NotifyMentionedUsers` and then `NotifyThreadWatchers`.
After a new thread, `Forum::Thread::Create` defers `Forum::Thread::Notify`, which runs `Forum::Thread::NotifyCategoryWatchers`.
A new thread's opening post also goes through `Forum::Post::Notify`, so it notifies the people it mentions.
`User::Notifications::AboutForum` holds what the three notifications share, and `TYPES` lists them.
A new-thread notification stores the thread, and shows its opening post.

- Each person hears about a post once. If a post mentions someone who watches the thread, they get only the mention. `Forum::Post::RetrieveNotifiableUsers` leaves out anyone who already has a mention or new-post notification about the post.
- A new thread notifies the people who watch its category, the category's parent, or either one narrowed to the thread's track, exercise, language or lack of a track (`Forum::CategoryWatch.covering`). Each person gets one notification, however many of their watches match, and the narrowest one counts as its cause. The notification stores that watch's category and filter (`watched_category_key` and `watched_filter`), which its email names and its Unwatch link stops.
- Someone who watches the category and is mentioned in a new thread's opening post gets both the new-thread notification and the mention.
- Nobody hears about their own post, a deleted opening post, a post by a disabled author, a thread they muted, or a thread they can't see (`Forum::Thread#visible_to?`). A mute stops mentions too. If a post or its thread is deleted before `Forum::Post::Notify` runs, the job finds nothing and is dropped.
- Mentions come from the post's rendered HTML. `Forum::Post::RenderMentions` gives each mention of a real user the `mention` class, and `Forum::Post::RetrieveMentionedUsers` reads them back, so mentions in code and links don't count. When a post is edited, `Forum::Post::Update` defers `NotifyMentionedUsers` again, and only people mentioned for the first time hear about it.
- A post notifies at most 10 people through mentions, as on Discourse (`Forum::Post::NotifyMentionedUsers::MAX_NOTIFIED`).
  Only the first 10 distinct people mentioned in a version can hear about it, and the people after them still show as mentions.
  An edit can notify newly mentioned people only while the post has had fewer than 10 mention notifications, so edits can't take it past 10 in total.
- If the post's author is untrusted (`User#untrusted?`), their mentions notify nobody.
  Their thread still notifies the category's watchers, and their reply still notifies the thread's watchers.
  The trust level is checked when the job runs.
  An untrusted author's post is held until Jev clears it, and the watchers' notifications wait with it, but no mention notifications were made, so clearing the post sends none.
  If the author edits the post after becoming maturing or trusted, the edit notifies the people it mentions.
- To stop a busy thread sending an email for every reply, someone who has an unread forum notification about a thread gets no more new-post notifications about it until they read it. A mention isn't held back by this. Every forum notification's `path` is the thread's path, and `Forum::Thread::UpdateReading` marks the thread's notifications read whenever someone reads it, so the next post notifies them again.
- Reading a thread marks its notifications read only if the reader can see their post (`User::Notification::MarkRelevantAsRead`).
  A pending notification about a post the reader can see is marked read too, so a post made while the reader has the thread open never shows in the dropdown or sends an email.
  If the post, or a new thread's opening post, is held for moderation and hidden from the reader, its pending notification stays pending. An unread notification about a post that became held afterwards is marked read as usual.
  Once the post is cleared, the notification shows as normal, and the reader's next visit to the thread marks it read.
- The notification's `moderated_content` is the post, so if the post is held for moderation (waiting for Jev, flagged, or by an author in purgatory or disabled), the notification waits with it and nothing shows in the dropdown. If the post becomes held after its notifications went out, `Moderation::HoldNotifications` takes the unread ones back to pending, as for any moderated content. A post that is held can be what keeps its thread out of lists, so for a held post only the category's audience is checked. A rejected post is deleted, and its notifications go with it.
- A new-thread notification's `moderated_content` is the thread's opening post.
  The things that hold the opening post (waiting for Jev, flagged, or an author in purgatory) are the things that hold the thread back from others, so the notification waits while the thread is held back.
  When a moderator or Jev clears the post, or the author leaves purgatory or is enabled again, `Moderation::ReleaseNotifications` sends it.
- Deleting a reply or a thread deletes the notifications about it, so their emails don't go. Before any other email goes, `email_should_send?` checks again that the person sees the post as normal (`Forum::Post#content_visible_to?`): the post isn't a deleted opening post, isn't flagged, its author isn't disabled or in purgatory, and the person can still see the thread.
- Every email has a View thread button. New-post and new-thread emails also have an Unwatch button, and a mention email has none, because the person may not watch anything. The Unwatch link opens the thread at its usual localised URL with a token, such as `/de/forum/t/<slug>/<id>?unwatch=<token>`, and works without signing in. The token is signed with the app's secret (`Forum::UnwatchToken`) and names the person and the thread, and, for a new-thread email, the watched category and its filter. It never expires, like the unsubscribe token in the communication preferences. A token or notification with no filter is about the whole category. Opening the link changes nothing, and the reader confirms in a modal, so a mail scanner that opens links but never presses buttons unwatches nobody. `Inertia::Forum::Thread` checks the token and sends the `unwatch` prop: `{ isValid: false }` for a bad token or one for another thread, and otherwise the token, the category and `isViewer` (whether the signed-in user is the person the email went to). A page with `?unwatch=` is never cached. On a bad token, the page shows a toast saying the link isn't valid. On a good one, `thread/UnwatchModal.tsx` opens. For a new-post email it asks "Stop emails about this thread?", and Unwatch sends the token to `PATCH /api/v2/forum/threads/:id/unwatch` (`API::Forum::Threads::UnwatchesController`), which mutes the thread and returns `{ isWatching, watchersCount }`. If the reader is the person the email went to, or isn't signed in, the thread's watch button and watchers count update too. For a new-thread email it asks "Stop emails about new threads in “<category>”?", and Unwatch sends the token to `PATCH /api/v2/forum/categories/:id/unwatch` (`API::Forum::Categories::UnwatchesController`), which stops that watch and leaves the person's others. Each endpoint checks that the token names its thread or category. A toast then says what changed. Once the modal closes, or after a bad token's toast, `router.replace` takes `unwatch` out of the URL and the props, so a reload doesn't open it again.
- Each email quotes the start of the post as plain text, up to 400 characters, with each spoiler and `<details>` block replaced by "(spoiler hidden, view it on Exercism)" (see "Spoilers").
- The emails and the dropdown put thread and category titles in quotation marks. The marks are part of each locale's translation, around the interpolation (English “%{thread_title}”), so each language can use its own.
- To preview the emails, run `bin/rails forum:seed_dev` and open `/rails/mailers/notifications_mailer/forum_thread`, `forum_post` or `forum_mention`.

## The thread page

Each post is a card.
The pages call a thread with a marked reply "Resolved" and "Unresolved" otherwise, and the marked reply its "resolution".
The code, the API and the search filter use the same words (`resolution_post_id`, `isResolved`, `status:resolved`), and `?status=` and `status:` still accept the old `solved`, `unsolved` and `answered`.
The resolution has a green border and a "Marked as the resolution" tag.
In a resolved thread, the original post ends with a box that says who resolved it, who marked the resolution and how it starts, wherever it is in the thread (`AnswerBox`).
The thread's `resolutionPost` has the resolution's `id`, `number`, `author`, `excerpt` and `markedBy`.
The excerpt leaves out spoilers (`details` and `[spoiler]`) and code blocks, as search excerpts do (`Forum::Post::Excerpt`).
While a moderator checks the resolution, it has no author and an empty excerpt.
`forum_threads.resolution_marked_by_id` records who marked the resolution (the thread's author or a moderator).
Unmarking or deleting the resolution clears it, and deleting that user's account sets it to null.

A reply to a post other than the first has a small "In response to bob" link in its header, before the time, with an arrow curving up to that post. On a phone it drops to a line of its own under the name, so the header doesn't wrap.
A link to another post (`PostLink`) scrolls to it if it is on the page, and loads its page if not. The post is outlined for a moment (`utils/forum/jump-to-post.ts`). A quote made with the Quote button ("@handle wrote:" and a blockquote) is shown as one block with the person's avatar and name. `utils/forum/post-quotes.ts` does this in the browser. It looks for the quoted words in that person's posts on the page, and if it finds them, clicking the quote jumps to the post.

Each code block has a bar with its language and a Copy button (`utils/forum/code-blocks.ts`), and the forum's own syntax colours.
A block of plain text (`plain`, which the renderer gives a block with no language, `plaintext`, `text` or `txt`) has only the Copy button in its bar.

Selecting text in a post shows a toolbar: Quote, Copy Quote, and Share, which copies a link to the post. Triple-clicking a paragraph shows it too. Chrome and Safari end that selection at the start of the next block, which after a post's last paragraph is the post's footer, so the toolbar trims the selection to the post's text when everything outside it is blank (`withinContent` in `thread/QuoteSelection.tsx`). Quote puts the passage in the reply at the editor's cursor, as its own paragraph, and puts the cursor after it with the focus in the editor (`addQuote` in `utils/forum/markdown-editing.ts`), so you can type straight away. If text follows the quote, the cursor is on a line of its own, with an empty line above and below. If the dock was closed, the quote goes at the end of the draft. Each post also has a button that copies its link.

A moderator can lock a thread with the Locked switch. In a locked thread, everyone but moderators loses every way to reply: the posts' Reply buttons, "Reply to this thread", the Quote button in the selection toolbar and the reply page, which sends them back to the thread. If a student's reply dock is open for a thread when it stops taking their replies, `ThreadView` closes the dock, and the draft stays. Below the last post, a bar says the thread is locked, and for moderators it adds that only moderators can reply. The server refuses a reply from anyone else with `forum_thread_locked`. The thread's glance box and its row in the thread list are tagged Locked.

After the title, the thread's author and moderators have a pencil (`thread/EditTitleButton.tsx`), shown when `viewerState.canEditTitle` is true. Moderators can always rename a thread. Its author can while it is unlocked and its opening post is neither flagged nor deleted (`Forum::Thread#title_editable_by?`). `Forum::Thread::UpdateTitle` saves the title. A rename never hides the thread or its opening post, and never changes a moderation status. A new title from the thread's author goes to Jev in a job (`Moderation::CheckReplacement`), unless the author is trusted. If Jev flags it, moderators get a review item about the thread, with the opening post as its record, the new title as its text and the old title in `replaced_text`. It shows on Posts to check as its own card, with Approve title and Reject title. Approving keeps the title. Rejecting puts the old title back while the flagged title is still the thread's title, and otherwise leaves the current title alone (`Moderation::ApproveReplacement` and `Moderation::RejectReplacement`). Neither touches the post. A moderator's rename isn't checked. The slug changes with the title, and the old URL redirects to the new one. The title's old versions aren't kept.

Beside the author's name is a chip with their reputation and an icon for each of their flairs (`components/user-identity/UserCredentials.tsx`, which any page on the site can use). The reputation and each icon open the site's hover cards, on hover and on focus. `Forum::SerializeAuthor` sends `reputation` as a number, so that the chip can shorten it in the reader's locale, and `flairs` in the order to show them. Both are columns on `users`, so they cost no queries. `exercism-agent` and the ghost user have no chip: `Forum::SerializeAuthor` sends null as their reputation and no flairs. The post's avatar has no flair, because the chip shows it.

Beside the thread (`ThreadGlance`) are the numbers of posts, views, likes and people watching, and below them a box. The box has a link to the exercise if the thread is about one, the status, the track if there is no exercise (a link to the track's list only in a `track_specific` category), and a short timeline (who started it, the replies in between, who replied last). The timeline says who replied last only if the thread's last post is a reply (`isLastPostReply`). Every reply is posted after the opening post, so the last post is a reply if it is later than the opening post (`Forum::Thread#last_post_reply?`). If the starter replied last, the timeline names them twice.
While others see the opening post as being checked, the server leaves out the thread's author, and the timeline's first line says "Thread started" without naming anyone, even to the author. The timeline says how many people wrote the replies in between only when all the posts are on one page. Under 960px wide, they are below the posts and the Reply button.

On a phone (under 720px), the numbers and the box are left out, because below the thread readers would only find them after every post, and only the moderators' box shows.
At the end of the thread on a phone, the pager is centred and "Reply to this thread" is a full-width button under it.

Moderators have a second box below it, with dropdowns for the category, and for the track and exercise in a category about tracks, or the language in Translation.
A thread moved to a category without a track filter keeps its track and exercise, though the box no longer offers them.
`moderation` has the categories they offer, and is null for everyone else. The track dropdown fetches its tracks (see "Tracks in the pickers"). Below them, under "Thread", Locked and Pinned are switches, and under "Posts" is Move posts (see "Moving posts"). Each change goes to `PATCH /api/v2/forum/threads/:id` and the page shows the thread that comes back (`threadChanged`). While a change saves, only its own control is disabled (and the exercise dropdown, while the track saves), so the other controls don't grey out and back. The exercise dropdown lists the exercises of the thread's track, from `GET /api/v2/forum/tracks/:slug/exercises`. Each dropdown sits under its label at the box's full width.

Every dropdown in the forum is the website's `SingleSelect`, never a native `<select>`: `TrackPicker` for tracks and `ForumSelect` (`components/forum/common/ForumSelect.tsx`) for categories, exercises and other plain lists, with each area indented under its category. `components/forum/common/Fields.module.css` styles them all the same way: they fill their column, cut long names with an ellipsis, are flat and are 40px tall (`compact`).

A track picker's open list starts with a box that filters the tracks by title as you type.
Titles that start with the text come first, and Enter in the box picks the first match.
It is the `filter` prop of `SingleSelect` and `TrackSelect`, and the other dropdowns don't set it.
While there is text in the box, "Any track" and "No track" are left out.
The box takes the focus whenever the list opens, by mouse, keyboard or touch, so you can type straight away.

## The breadcrumb trail

Every page but the thread list starts with a trail of links from the forum's front page to the page above the one being shown (`hooks/forum/use-forum-crumbs.ts`). It leaves out the page itself, because the page's title is just below. A thread about no track ends with General if the reader came from a list filtered by General.

| Page        | Trail                                                |
| ----------- | ---------------------------------------------------- |
| A thread    | Community Forum › category › area › track › exercise |
| A reply     | Community Forum › the thread's title                 |
| Search, new | Community Forum                                      |

On a phone or a small tablet (under 900px) the trail shows only its last link, back to the page above (‹ C#).

## Tracks in the pickers

The track pickers are in the list's category cards, the advanced search, the composer and the moderators' box. About 70 tracks are active, so the pages don't send them. Each picker loads them from `GET /api/v2/forum/tracks`, which returns `{ tracks }` with each active track's `slug`, `title` and `icon_url`, ordered by title. Anyone can call it, signed out included.

The list is the same for everyone, so others cache the response and the server keeps no copy. `Forum::RetrieveTracks` serializes the active tracks on each call. The response says `public, max-age=43200, s-maxage=600`, so browsers keep the list for 12 hours and Cloudflare keeps it for 10 minutes. A track that becomes active will appear in the pickers once both have expired. The fetch goes through `sendRequest`, which sets no cache option and no cache-busting parameter, so the browser's HTTP cache applies.

In React, `ForumTracks` (`components/forum/common/ForumTracks.tsx`) wraps a picker and hands it the tracks through a render prop:

```tsx
<ForumTracks>
  {(tracks) => <TrackPicker tracks={tracks} value={slug} current={track} ... />}
</ForumTracks>
```

Every picker is visible as soon as it is on the screen, so `useForumTracks` (`hooks/forum/use-forum-tracks.ts`) starts the request when the first one mounts. Every picker on the page shares that one request, and the list stays in memory for later visits within the forum. Until it arrives, the children get null, and a small spinner takes the place of the dropdown's arrow. If the request fails, the error is reported, the children get an empty list, and the next picker to appear tries again.

The server's render never has the list, because the request starts in an effect. So that the server renders the right choice, a page sends the chosen track itself, and `TrackPicker` shows it from `current` until the list arrives. The list page sends `selectedTrack` (`slug`, `title` and `iconUrl`) beside `track`, and its heading uses it too. The moderators' box uses the thread's own `track`. The composer and the advanced search render only in the browser, so they show the slug until the list arrives.

## Track and exercise icons

A thread's `track` has the track's `slug`, `title` and `icon_url`, and its `exercise` has the exercise's `slug`, `title`, `icon_url` and `url` (its page). The track pickers and the exercise lists (`GET /api/v2/forum/tracks/:slug/exercises`) send `icon_url` as well. Each comes from `Track#icon_url` and `Exercise#icon_url`, which use the exercise's `icon_name`. They point at the fallback icons when a track or exercise has no icon of its own. `Icons::RetrieveManifest` holds the set of icons that exist in memory in each process, so each `icon_url` costs one lookup in that set.

## Writes

Creating threads, replying, editing, deleting and marking resolutions all go to the JSON API, as the rest of the website does. The pages don't reload afterwards. Each endpoint returns the resources it created or changed, and the page updates itself from them.

The forum's controllers, pages and endpoints alike, read single values with `ScalarParams` (`app/controllers/concerns/scalar_params.rb`). `string_param` ignores a hash or an array, such as `?page[a]=1` or a JSON object sent as a title, and `number_param` turns a page, post number or id into an integer the database can take, so a huge `?page=` shows an empty page.

| Write             | Endpoint                                                                                                           | Response                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| ----------------- | ------------------------------------------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| New thread        | `POST /api/v2/forum/threads` (`category_id`, `title`, `content_markdown`, `track_slug`, `exercise_slug`, `locale`) | `{ thread }`, and the client visits the thread                                                                                                                                                                                                                                                                                                                                                                                                                   |
| Sort a thread     | `PATCH /api/v2/forum/threads/:id` (`category_id`, `track_slug`, `exercise_slug`, `locale`, `locked`, `pinned`)     | `{ thread }`. For moderators only (`forum_moderator_required`). Only the keys in the request change, a null `track_slug` clears the track and the exercise, and a null `locale` clears the language. `locked` and `pinned` are `true` or `false` (anything else is `forum_invalid_flag`), and they lock, unlock, pin and unpin the thread by setting `locked_at` and `pinned_at`. A bot user with the moderator role and an API token can sort threads this way. |
| Rename a thread   | `PATCH /api/v2/forum/threads/:id/title` (`title`)                                                                  | `{ thread }`. For moderators always, and for the thread's author while it is unlocked and the opening post is neither flagged nor deleted (`forum_thread_title_not_editable`). It shares the 5-a-minute limit of post edits.                                                                                                                                                                                                                                     |
| Watch, mute       | `POST`, `DELETE /api/v2/forum/threads/:id/watch`                                                                   | `{ isWatching, watchersCount }`                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| Watch a category  | `POST`, `DELETE /api/v2/forum/categories/:id/watch` (`track_slug`, `exercise_slug`, `locale`)                      | `{ isWatching }`                                                                                                                                                                                                                                                                                                                                                                                                                                                 |
| Delete thread     | `DELETE /api/v2/forum/threads/:id`                                                                                 | `{ thread }`, the thread as it was, and the client goes to `thread.category`                                                                                                                                                                                                                                                                                                                                                                                     |
| Reply             | `POST /api/v2/forum/threads/:id/posts`                                                                             | `{ post, thread, viewerState }`                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| Edit post         | `PATCH /api/v2/forum/posts/:id`                                                                                    | `{ post, thread }`                                                                                                                                                                                                                                                                                                                                                                                                                                               |
| Delete post       | `DELETE /api/v2/forum/posts/:id`                                                                                   | `{ post, thread, is_thread_deleted }`. `post` is null for a removed reply, and the placeholder for an opening post its author deleted. When deleting the opening post deleted the thread, `is_thread_deleted` is true and `thread` is the thread as it was                                                                                                                                                                                                       |
| Mark resolution   | `PATCH /api/v2/forum/threads/:id/resolution` (`post_id`)                                                           | `{ thread, posts }`                                                                                                                                                                                                                                                                                                                                                                                                                                              |
| Unmark resolution | `DELETE /api/v2/forum/threads/:id/resolution`                                                                      | `{ thread, posts }`                                                                                                                                                                                                                                                                                                                                                                                                                                              |
| Move posts        | `POST /api/v2/forum/threads/:id/move` (`post_ids`, and `to`: `{ thread_id }` or `{ title, category_id }`)          | `{ thread, postNumber }`, with the destination thread and the number of the first moved post in it, which the client visits. For moderators only (`forum_moderator_required`). See "Moving posts".                                                                                                                                                                                                                                                               |

Posts are serialized for the signed-in user, so a placeholder is the same as the thread page shows. `posts` in a resolution response are the posts whose `isResolution` changed. `viewerState` in a reply has the new post in `editablePostIds` and `deletablePostIds`. Each write keeps the permission, onboarding, audience and locked-thread checks of the page it came from.

Failures use the API's normal error JSON. A validation failure is a 400 with `error.errors`, a list of messages for each field. A refused action has an error `type` such as `forum_thread_locked` and its `message`. A rate limit is a bare 429. `ForumRequestError` in `utils/forum/api.ts` carries the message to show.

Each user's writes are limited with `rate_limit_for_user` in the API controllers. `config/initializers/rack_attack.rb` raises the per-IP limit of the delete and resolution endpoints to 10 a minute. The other writes use its default of 5.

### Updating the thread page

`hooks/forum/thread-page-updates.ts` makes every change to the thread page's props after a write. A component calls the API and then one named update, and never changes props itself. Each update is made in one step with `router.replace`, using the props the page has at that moment. If the browser has moved to another page by then, it changes nothing.

- `postAdded` adds the reply to the page (or replaces it, if a live refresh brought it first), replaces the thread (counts, last poster), adds the post to the writer's `editablePostIds` and `deletablePostIds`, and sets `postNumber` so the page scrolls to it. It changes the URL to the post's URL in the history entry Inertia manages, without a request, so Back and Forward still work. It clears the page's `replyDraft`, because the server deletes the draft. If the reader isn't on the thread's last page, or that page is full (`posts.meta.perPage`), it visits the post's URL instead. Changing the URL makes Inertia drop a live refresh that is under way, so it then asks for the live props again.
- `postChanged` replaces the edited post and the thread, because the thread's resolution box quotes the resolution.
- `postDeleted` takes a removed reply off the page, and takes its number out of the replies to it on the page. For an opening post its author deleted, it puts the placeholder in its place. It replaces the thread (counts, last poster, resolution), and takes the post out of `editablePostIds` and `deletablePostIds`. If deleting the opening post deleted the thread, it visits the thread's category.
- `resolutionChanged` replaces the thread and the posts whose flag changed.
- `threadChanged` replaces the thread after a moderator changed its category, track or exercise, or someone renamed it.
- `watchChanged` sets `viewerState.isWatching` and the thread's `watchersCount`. `postAdded` sets it too, from the reply's `viewerState`.
- `likeChanged` sets the post's likes, the thread's total and whether the user likes the post.
- `postReported` replaces a flagged post with the message that a moderator is checking it.
- `threadDeleted` visits the thread's category.

The thread's `lastReadPostNumber` is not on the page. The server marks the writer's new reply as read. `Shift+l` asks for it with `GET /api/v2/forum/threads/:id/reading` (see "Keyboard shortcuts").

### Live updates

A signed-in reader's thread page keeps itself up to date while it is open.
`thread`, `posts`, `viewerState` and `moderation` are Inertia live props (`live` in `app/inertia/page.rb`), and they listen to the thread's stream.
When something on the thread changes, the server sends that stream a message that says only that there was a change, and the browser reloads those props through the page's controller.
So each reader gets the posts they are allowed to see, as on a page load.

- **Sending.** `Forum::Thread::NotifyReaders` sends the message once the transaction has committed. Most of the forum's writes skip callbacks, so every command that changes what the page shows calls it. A new one has to call it too. `test/commands/forum/thread/notify_readers_test.rb` lists the writes.
- **What the reader sees.** A new reply appears at the end of the last page. If that page is full, only the pagination changes. Edits, deletions, likes, the resolution and moderators' decisions change in place. `postNumber` isn't live, so the page doesn't scroll, and the reply dock is in the layout, so whatever is being written stays.
- **Listening.** `InertiaChannel` takes signed-in users only, and only stream names signed by the server. The page uses the socket that the rest of the site's channels use (`inertia/live-transport.ts`). Signed-out visitors' pages are cached, so their props are ordinary computed ones.
- **A refresh that fails.** The page stays as it is, and the next change refreshes it (`inertia/page-load-fallback.ts`). A 404 means the thread was deleted or the reader can't see it any more. Then the page stays, and `ThreadView` says so in a dialog with "Back to category" and "Close". The reply dock stays open, so whatever was being written can be copied, but its publish button is disabled (`goneThreadId` in `useReplyDock`) until the server sends the thread's page again, as when a hidden thread comes back. `ReadingTracker` stops saving, and drops a save it hadn't sent yet.
- **Names.** A live prop's name is in camelCase in the page object. The browser looks for the name among the page's props, which are in camelCase, and never reloads one that it doesn't find.
- **Back.** Inertia doesn't refresh live props when Back restores a page.

The thread lists do the same with `threads`, `threadStates`, `counts` and `tabCounts`.

- **What a list listens to.** Each category has a stream (`Forum::Category#live_stream`). A list listens to the categories it covers that the viewer can see. `Forum::Thread::NotifyReaders` sends to the thread's category as well as to the thread, and to both categories when a thread moves between them. Likes, edits and reports don't show in a list, so they pass `lists: false`. A category's list hears nothing from other categories, so its cards' counts for them change only with its own.
- **Rows never move by themselves.** If the same threads come back in the same order, the rows show their new details. If the threads or their order have changed, the rows stay where they are and still show their new details and unread marks, and a bar at the bottom of the screen says "2 new or updated threads" (`threads/ThreadListChangedBar.tsx`). Its Show button shows the new list. The rows of the new and updated threads then light up once and fade (`changedIds`), unless the reader prefers reduced motion. If threads only left the list or changed places, the bar says "The list has changed". `hooks/forum/use-held-threads.ts` holds the rows. A list that the reader asks for, such as another page or the same tab again, shows at once.

Messages has its own channel (see "Private messages").

## Who can see and do what

- Anyone can read the forum, and so can users who haven't onboarded. `Forum::BaseController` skips both checks, and a controller that needs a user calls `authenticate_user!` and `ensure_onboarded!`. Both are the application's own, so a sign-in redirect, a 404 or a rate limit is an ordinary response. If an Inertia visit gets one, the browser loads the visited URL as a normal page (`inertia/page-load-fallback.ts`).
- `Forum.moderator?` decides who counts as a forum moderator: a user with the website's `moderator` role (admins count too). Moderators can see the Moderators area and Bootcamp. They can't see the Maintainer admins area unless they are also maintainer admins. They can edit and delete anyone's posts and threads in the categories they can see, reply and edit in locked threads, and mark any thread's resolution.
- The system user (user 1, `exercism-agent`) can see and do everything in the forum, whatever roles its account has.
  `Forum.all_access?` decides this, and `Forum.moderator?` and `Forum::DetermineAudiences` both use it, so it counts as a moderator and sees every area, the Maintainer admins area included.
- A moderator's edit of someone else's post makes a revision that records the moderator as the editor, so the edit history shows who made each edit. `viewerState` has `editablePostIds` (every post, for a moderator), `deletablePostIds`, `canMarkResolution` and `canReply`.
- `viewer` is shared with every page: the signed-in user (`handle`, `isOnboarded`, `isModerator`), or null. Read it with `useViewer()`. A page's other per-user props (`threadStates`, `viewerState`) are empty or null for a signed-out visitor.
- A link that opens a composer only does so for a user who can post. Anyone else follows the link, and the page sends them to sign in or to onboarding. A signed-out visitor who presses Like goes to `/users/sign_in?auth_return_to=` and comes back.

## Reputation for helping

Once a thread has a resolution, or nobody has posted in it for 7 days, `AwardForumReputationJob` asks Jev who helped the person who started it (`Forum::Thread::DetermineHelpLevels`), and `Forum::Thread::AwardReputation` gives each helper a forum help token.
Jev reads the first 50 posts that others see as normal, and the resolution, each cut to 3,000 characters, so only people with a post among those can earn a token.
A helper's token is `positive` or `significant`, as Jev scores their contribution.
The person Jev names as giving the solution gets `solved`, if Jev also scored their contribution above 0.
Tokens are never lowered or removed. If someone earns a higher level in the same thread later, their token goes up to it.
A new post sets the thread's `reputation_awarded` back to false, so it is scored again.

## The Discourser badge

The Discourser badge ("Joined Exercism's forum") goes to people who have taken part in the forum.
Once others can see a thread or reply someone wrote, they get the badge (`Badges::DiscourserBadge#award_to?`, which reads `Forum::Post.shown_to_others`).
Each time a post's moderation status changes, `Forum::Post::HandleModerationStatusChange` queues `AwardBadgeJob` (`Forum::Post::QueueDiscourserBadge`), so a trusted author's post counts as soon as it is posted, and a post held back for Jev or a moderator counts once it is cleared.
A rejected post never counts. If someone comes out of purgatory, `Forum::Post::HandleAuthorModerationStatusChange` queues the badge too, because others can now see their posts.
`DiscourserBadge.worth_queuing?` skips the job once the author has the badge, so only their first visible post queues one.
People who got the badge by signing in to the old Discourse forum keep it.

## Moving posts

Moderators have a Move posts button in their box beside a thread (`ModeratorControls`). It gives each post a checkbox (`hooks/forum/use-post-selection.ts`), apart from the opening post, which stays with its thread, and posts being checked, which show as placeholders. Clicking anywhere on a post chooses it too. A bar at the bottom of the screen counts the chosen posts (`MovePostsBar`), and Cancel or Escape stops. Posts that others don't see as normal (`isModeratedPost`) have no checkbox either. Its Move button opens `MovePostsModal`, which moves them to a new thread, with a title and a category, or to an existing thread found by searching titles. It sends them to `POST /api/v2/forum/threads/:id/move`, and then the browser visits the first moved post in its new thread.

`Forum::Thread::MovePosts` moves them. A post moves by changing its `thread_id` and `number`, and keeps its id, so its likes, edit history, review items and upload references go with it. A reply link between a moved post and a post left behind is dropped, because its number would point into the wrong thread. The command refuses the opening post (`forum_opening_post_not_movable`), posts from another thread and posts that others don't see as normal (`Forum::Post#shown_to_others?`).

- **A new thread.** The first moved post becomes post 1 and the thread's opening post, and its author becomes the thread's author. The thread takes the title and category from the modal, and the opening post's time as its `created_at`. It has no track or exercise until a moderator sets them.
- **An existing thread.** The moved posts take the numbers after its `last_post_number`.
- **Numbering.** The moved posts keep their order. The posts left in the source keep their numbers, so the source has gaps where the moved posts were, as it does where posts were deleted. The source keeps its `last_post_number`, so it never gives those numbers out again. A link to a moved post's old number opens the page of the source where the post was.
- **Locking.** The command locks the source thread, and the destination if it already exists, in id order, so two moves can't deadlock. It holds the locks only while the posts move. Afterwards `Forum::Thread::UpdateCounts` works out each thread's counts under its own short lock, and its last post, and defers working out its People column (`Forum::Thread::UpdatePosters`).
- **Afterwards.** The destination's `reputation_awarded` goes back to false, so its new helpers are judged. If the source's opening post was deleted and the last reply from someone else moved out, the source is deleted, as `Forum::Post::Delete` does when that reply is deleted.
- **The resolution.** If the source's resolution moves, the source has no resolution. A destination keeps its own.

## Moderation

The forum uses the website's moderation, as mentoring and solution comments do. `Forum::Post` includes `Moderatable`, and the forum makes two kinds of call into it: `Moderation::Moderate` when a post is written or edited, and `Moderation::ReportContent` when someone flags one. The moderation pages show forum posts as "Forum post", with a link to the post in its thread.

- **Writing.** `Forum::Post::Create` (and so `Forum::Thread::Create`) and `Forum::Post::Update` call `Moderation::Moderate` after saving. New posts start as unclassified (the column's default). An untrusted author's post becomes unchecked (presume unsafe) and is hidden from others while Jev checks it. A maturing author's post shows while Jev checks it. A trusted author's post is skipped. Jev checks a thread's title with its opening post. `bin/rails forum:seed_dev` marks its sample posts as skipped.
- **Flagging.** Each post has a Flag button (`post/FlagButton.tsx`), which opens `post/FlagModal.tsx` and sends the reason to `POST /api/v2/forum/posts/:id/report`. `Moderation::ReportContent` decides who can report and applies the daily limit, and the author's trust level decides what happens: a trusted author's post stays visible and a moderator gets a review item, a maturing author's post is flagged, and an untrusted author goes into purgatory. The response has the post as the reporter now sees it, and the page shows that (`postReported`). `viewerState.canReport` is `User#can_report?`, and `viewerState.reportedPostIds` lists the posts the user has reported (`Moderation::RetrieveReportedIds`), whose flag is red. A report can't be taken back.
- **Disabling a user.** Disabling a user moves everything they wrote, in the forum and elsewhere, to the `author_disabled` moderation status (`Moderation::HideContentByAuthor`, called by `Moderation::UpdateUserStatus`). Each record keeps the status it had in `moderation_status_before_author_disabled`, and enabling the user gives it back (`Moderation::RestoreContentByAuthor`). While the author is disabled, any other status change, such as a moderator's decision, is kept for when they are enabled (`Moderation::UpdateContentStatus`), and a record saved by a disabled author is hidden at once (`Moderation::Moderate`). Every list, count, note and notification hold reads the post's own status, never the author's. For users disabled before this status existed, `bin/rails moderation:hide_disabled_users_content` moves their content, and it can run again.
- **What others see.** `Moderatable#moderation_visibility_for` decides, and an author in purgatory wins over the post's state. A post waiting for Jev (unclassified or unchecked, presume unsafe) is missing from the thread for everyone but its author and moderators (`Forum::Post.listed_for`). A flagged post, or any post by an author in purgatory, is a placeholder with `is_being_checked`, and the page shows "This post has been hidden while it gets checked by moderators." (`post/HiddenPostPlaceholder.tsx`). A disabled author's posts are treated as deleted: their replies are missing for everyone, moderators included, and their opening post is a placeholder that says "This post has been deleted". A rejected post is deleted, and a rejected opening post deletes its thread (`Forum::Post::HandleModerationStatusChange` calls `Forum::Post::Delete`).
- **What authors and moderators see.** They get the post with `moderation` (its state, and for moderators the review item of a flagged post), and `post/PostModerationNote.tsx` says why others don't see it as normal. A post by a disabled author always has the state `author_disabled`, even if it is flagged or waiting for Jev, so disabling a user from a post's band settles the post, and moderators see "Its author is disabled, so others see this post as deleted." with no buttons. On a flagged post, or a post by an author in purgatory, the author sees "This post is being checked by moderators", and moderators see "This post needs checking" with three buttons, which use the moderation pages' API. On a post waiting for Jev, the author and moderators both see "This post is being checked by our moderation systems", and moderators get the same three buttons.
  Such a post has no review item, so Approve calls `POST /api/v2/forum/posts/:id/approval` (`API::Forum::Posts::ApprovalsController`), which sets it to approved with `Moderation::UpdateContentStatus`, as a moderator approving a flagged post does.
  That shows it to everyone and releases its notifications, as Jev passing it would, and Jev's check then leaves it alone.
  Delete deletes it through the forum's own delete, and Disable user disables its author and rejects it.
  Moderators see the same banner and buttons on any other post with an open review item, such as a trusted author's post that someone reported. That post has the state `reported`, which only moderators get, and everyone can still like, quote, reply to and mark it as the resolution (`isModeratedPost` in `utils/forum/hidden-post.ts`). `Forum::SerializePosts` and `Forum::SerializeFeedPosts` find the open review items of all their posts in one query (`Forum::Post::RetrieveReviewItemIds`). Approve approves the post and closes its review items. Delete asks the moderator to confirm in a modal (`DeletePostModal`), which says that the whole thread and all its replies will go if it is the opening post, then rejects it, which deletes the post (or the thread, if it is the opening post). A post by an author in purgatory usually has no review item of its own, because the report that put the author in purgatory is about the author. Then the buttons decide as the "Users to check" page does. Approve asks the moderator to confirm, then approves the author (`POST /api/v2/moderation/users/:handle/approve`, the same as Permanently Approve User), which shows everything they wrote and stops Jev checking them. Delete asks the moderator to confirm, then deletes the post (or the thread, if it is the opening post) through the forum's own delete, and the author stays in purgatory for a moderator to decide on. Disable user asks the moderator to confirm, then disables the author and rejects the post (`POST /api/v2/moderation/users/:handle/disable` with the post as `content_type` and `content_id`, the same as Disable User on a post card on the moderation pages). `Moderation::DisableUser` rejects the post before it disables the author, so the post is deleted, as a rejection deletes it, and doesn't come back if the author is enabled again. Disabling a user stops them signing in, shows all their posts to others as deleted, and holds their posts' review items until a moderator enables them again. Nobody can like, quote, reply to, flag or mark as the resolution a post that others don't see as normal (`Forum::Post#shown_to_others?`), and nobody can edit a flagged post.
  Its author and moderators see no Like heart on it (`post/PostActions.tsx`).
- **Posts to check.** The moderators' box beside a thread says how many of the thread's posts need a moderator's decision, on every page of the thread: flagged posts, posts by authors in purgatory, and reported posts with an open review item. A disabled author's posts never count. `Forum::Thread::RetrievePostNumbersToCheck` finds their numbers for `moderation.postsToCheck`. A decision in a post's banner reloads the `moderation` prop with the posts, and deleting a post takes its number out.
- **Threads.** A thread follows its opening post and its author. Its author holds it back from others while they are in purgatory, whenever they started it. Only untrusted (new) accounts go into purgatory, so they have no older threads worth keeping listed. Its opening post holds it back while it waits for Jev, is flagged or has the `author_disabled` status. Once someone other than the author has a reply that others see as normal, the thread shows for everyone, so people who replied can get back to it: readers see "This post has been hidden while it gets checked by moderators." in place of an opening post that is being checked or flagged or by an author in purgatory, "This post has been deleted" in place of a disabled author's opening post, and the replies as normal. A held thread is in nobody's lists, searches or counts but its author's and moderators', and is a 404 for everyone else. A held thread with an `author_disabled` opening post has nothing left for a moderator to decide, so it is in nobody's lists, searches or counts, moderators' included (`Forum::Thread.listed_for`), and only moderators can open it (`Forum::Thread.visible_to`). If others see the opening post as being checked, lists show the thread with no author.
- **The visible flag.** `forum_threads.visible` stores whether a thread is in everyone's lists, so lists, counts, searches, sitemaps and the posts feed read the flag (`Forum::Thread.listed_for`, `listed` and `visible_to`) and never work out the rule. Moderators' lists also leave out a held thread if its opening post has the `author_disabled` status, which the partial index on opening posts' statuses finds. `Forum::Thread::UpdateVisibility.(thread)` holds the rule. It looks at the replies only if the author or the opening post holds the thread, and writes only when the resolution changes. A caller that knows the resolution passes `visibility:`. `Forum::Thread::UpdateVisibilities` works out the same rule in SQL for many threads at once. These call it: a post's moderation status changing (`Forum::Post::HandleModerationStatusChange`, which covers new posts, edits, Jev's checks, flags and moderators' decisions), deleting a post, moving posts, a user going into or out of purgatory or being disabled or enabled (every thread they started or replied to, through `Forum::Post::HandleAuthorModerationStatusChange`), resetting an account, the Discourse import and the development seeds. A new thread starts out of lists until its opening post has a status. `test/commands/forum/thread/update_visibility_test.rb` checks each case of the rule directly, and that `UpdateVisibilities` agrees with `UpdateVisibility`.
- **Unread.** Only a thread someone watches can be unread (see "The thread list").
  A watched thread is unread for a member if its `last_visible_post_number` is after their reading, so a reply waiting for Jev or by a disabled author never leaves a thread unread.
  A member's own replies that others don't see yet don't count, because writing a post moves its author's reading to it.
  Moderators see those replies on the page, so for them a thread is unread if a post that isn't deleted, and isn't by a disabled author, comes after their reading (`Forum::Thread.newer_than_reading_sql`).
  They check `last_post_number` first, so most threads need no look at the posts.
  That number can belong to no post: a deleted reply leaves it unused, and an imported thread keeps Discourse's numbering, which can end with a small action or a deleted post (see the Discourse import's readings).
  Such a thread isn't unread for a moderator who read up to the last post.
  The number on a list's unread marker counts the posts everyone sees after the reading, or for a moderator every post listed for them (`Forum::Thread::RetrieveStatesForUser`).
- **Search.** Only the posts the person searching can read are searched (`Forum::Post.readable_by_sql`). Moderators search the posts listed for them, so a disabled author's replies are left out. A thread can still match on its title, and then the search page shows no excerpt if the person searching can't read its opening post (`Forum::SerializeSearchResults`).
- **Counts.** `posts_count` counts the posts everyone sees, the same posts a signed-out visitor pages through (`Forum::Post.listed_for(nil)`): the opening post always, and the replies that aren't waiting for Jev or by a disabled author. `last_visible_post_number` is the number of the last of them (`Forum::Thread::CountPostsEveryoneSees`), which the unread counts read. Posts waiting for moderation count as normal in `last_posted_at` and `last_post_user`. A post's moderation status changing works out the counts again, and disabling an author, or enabling them again, works out the counts of every thread they posted in again (`Forum::Thread::UpdateCounts`, through `Forum::Post::HandleAuthorModerationStatusChange`). A thread's pages use `posts_count` to count their pages when the viewer sees what everyone sees (signed out, or a member with no replies that others don't see), and count the posts for moderators and for the authors of hidden replies (`Forum::Post::RetrieveForThread`). So do the sitemaps.
- **The moderation pages.** A moderator sees review items, and the recent posts on Users to check, only for forum posts in categories they can see. So only maintainer admins see posts from the Maintainer admins area there, count them in the sidebar, or approve and reject them (`Forum::Post.moderation_unreadable_by`, `ModerationItem.readable_by`).
- **Trust levels.** `Moderation::TrustLevel` counts a user's forum posts that others can see.
- **Notifications.** The forum's notifications go through `User::Notification::Create` and wait for moderation as mentoring's do (see "Notifications and emails").

## Deleting posts and threads

Deleting removes what was deleted. Nobody can undo it or see what it said, moderators included. `Forum::Post::Delete` and `Forum::Thread::Delete` do the work, and the page confirms it with a toast (`react-hot-toast`, which `ForumLayout` holds).

- **Replies.** Authors can delete their own replies at any time, in locked threads too. Moderators can delete anyone's reply. The row goes, with its edit history, its likes, any notification that names it as its moderated content (and so any email about it not yet sent) and its references to uploaded images, which leaves images only it used to the nightly cleanup (see "Deleting abandoned images"). If it was the resolution, the thread has no resolution. Posts that replied to it stay, and lose their link to it. Search reads the rows, so it drops out of search.
- **The opening post.** Deleting the opening post deletes the thread, unless someone other than its author has a reply the author sees as normal. This is the same whether its author or a moderator deletes it, or a moderator rejects it. Replies waiting for Jev, flagged, or by authors in purgatory or disabled don't count, and go with the thread. Then the thread stays, so the replies still make sense, and the post keeps its place with its content, edit history and likes gone and `deleted_at` set. Everyone, moderators included, sees "This post has been deleted" in its place (`post/HiddenPostPlaceholder.tsx`), and nobody can edit, like, quote or reply to it. Clearing it sets its moderation status to skipped, because nothing is left to check, so a flagged opening post no longer keeps the thread out of lists. It is the only post with `deleted_at`. `Forum::Thread#deleted_with_opening_post?` says which way a delete goes, and `viewerState.deletingOpeningPostDeletesThread` tells the page, so the confirmation says what will happen. The author's confirmation offers to delete the thread when the thread goes. A moderator deleting someone else's opening post, from its bin or from its moderation band (`PostModerationNote`), is asked about deleting the post, and told whether the thread goes with it. To delete a whole thread, moderators use Delete thread in their box. Once the last reply from someone else goes from a thread whose opening post was deleted, the thread is deleted too, with any replies left by its author, and the page goes to its category. `Forum::Post::Delete` returns what it did (`:reply_removed`, `:opening_post_cleared` or `:thread_deleted`), and the API's `is_thread_deleted` follows it. The resolution box (`AnswerBox`) isn't shown under the placeholder.
- **Threads.** Moderators can delete any thread. Authors can delete their thread, with their own replies, while no one else has a reply they see as normal (`Forum::Thread#replied_to_by_others?`). Reputation earned in a deleted thread stays. Each forum reputation token keeps the thread's id and slug (`User::ReputationTokens::ForumHelpToken`), so it renders without the thread, with no link once the thread is gone, and after a thread is deleted, `Forum::Thread::ForgetReputationLinks` clears the cached copies of all the thread's tokens, found by their uniqueness key, in a job, so they are built again without the link. The thread's `Forum::ThreadReputationCheck` records stay too. Each one holds Jev's answers from one scoring of the thread, and refers to people by user id. `Forum::Thread::Delete` locks the thread, so a reply or a resolution that arrives meanwhile waits and then finds it gone, and removes the thread and its posts, with what a removed reply loses, and its readings, watches, anonymous views and reply drafts. It deletes these rows a table at a time, with no callbacks for each post, so a long thread holds the lock briefly. The page goes to the thread's category.
- **Confirmation dialogs.** Every question asked before a forum, moderation or conversation action goes through `components/forum/common/PostDialog.tsx`, never `window.confirm`: deleting a post or thread, approving or disabling a user from a post's moderation band, discarding unsaved changes to a post in the reply dock (`ReplyDock` asks while `useReplyDock`'s `pendingDiscard` is set), deleting a message, and every confirmation on the moderation pages (`components/moderation/ConfirmDialog.tsx`, used for rejecting, approving, disabling and enabling users and unblocking domains; `useModerationAction` only sends the request). Its CSS modules carry the forum's colours (`ForumTheme.module.css`) with the dialog, so it looks the same on any Inertia page. A page with its own copy passes `cancelLabel`.
- **Rejecting on the moderation pages.** Reject on the Review posts page (`components/moderation/PostCard.tsx`) asks first in a modal, which says what rejecting will do. `Moderatable#moderation_reject_consequence` names the outcome (`:hidden`, `:deleted`, `:opening_post_cleared` or `:thread_deleted`), and `PostCard` translates it: a forum post is deleted as Delete would delete it, so an opening post takes its thread with it only when nobody else has replied.
- **Review items.** A deleted post's moderation items stay, with the `content_snapshot` that `Moderation::CreateReviewItem` saved, so a reported post can be deleted and moderators still see what was reported. Deleting closes the open ones as resolved with the resolution `deleted` (`Moderation::CloseItemsAboutDeletedContent`). `Forum::Post#settle_moderation_items!` keeps them, and closes any still open, however the row is destroyed (the Discourse import removes stale posts with `destroy_all`), where `Moderatable` destroys other models' items. Rejecting an opening post that takes its thread closes the other posts' items with the moderator who rejected it (`Moderatable#moderation_actor`).
- **Numbers.** A deleted post leaves a gap in the post numbers. A number is never given out twice: `forum_threads.last_post_number` holds the highest number the thread has given out, new posts take the number after it, and nothing lowers it, so deleting or moving out the last posts leaves their numbers unused. A link to a deleted post's number opens the page where it was (`Forum::Post::RetrieveForThread`), and the page scrolls to the post after it (`ScrollToPost`).
- **Counts.** `Forum::Thread::UpdateCounts` works out the thread's `posts_count`, `last_visible_post_number` and `likes_count` again, and its last post (`Forum::Thread::UpdateLastPost`), and defers its People column (`Forum::Thread::UpdatePosters`). `posts_count` always counts the opening post, even once it is deleted or hidden, so the pages take one off it to count the replies. It isn't a counter cache, so creating a post leaves it to the moderation status the post gets.
- **Deleting a whole thread from the page.** Moderators have Delete thread in their box beside the thread (`ModeratorControls`, `thread/DeleteThreadButton.tsx`), which asks first in a modal that says all the replies will be deleted too. An author whose opening post is deleted has Delete thread on its placeholder (`post/HiddenPostPlaceholder.tsx`) once every reply left is their own (`viewerState.canDeleteThread`).
- **Links to hidden replies.** A reply has no `reply_to_post_number` for a reader who doesn't have the reply it answers on their page (`Forum::Post#listed_for?`, which matches `Forum::Post.listed_for`), such as one by a disabled author or one waiting for Jev.
- Cloudflare can keep serving a signed-out visitor's copy of a thread for up to ten minutes after something in it is deleted (see Caching).

## Deleting an account

When a user resets or deletes their account, `User::ResetAccount` calls `Forum::ResetUser` (and `User::DestroyAccount` runs `User::ResetAccount` first). It follows how mentoring handles a deleted user, so the conversations still make sense:

- If they are in purgatory or disabled, their posts are deleted first, each as Delete would delete it, so an opening post that others replied to stays as "This post has been deleted". Others don't see these posts as normal, and the ghost user's posts show to everyone. The ghost user can't be put in purgatory or disabled, and counts as trusted, so a report about one of its posts goes to a moderator as a review item.
- Their threads, posts and post revisions move to the ghost user (`User::GHOST_USER_ID`), and so do `last_post_user_id` on any thread where they posted last and `resolution_marked_by_id` on any resolution they marked. The People column of each thread they posted in is worked out again. Other people's likes on those posts stay.
- Their likes are deleted, and each liked post's `likes_count`, and its thread's, goes down by one.
- Their thread readings, thread watches, category watches and drafts are deleted.
- `Conversation::RemoveUser` takes them out of their private messages (see "Private messages").
- After the forum and their conversations are cleared, `User::ResetAccount` calls `UploadedImage::ResetUser`. Their uploaded images that anything still shows (any `uploaded_image_references` row) move to the ghost user, so the images keep loading in those posts and anywhere else that embeds them. Their other images, including any that only a draft showed, are destroyed one by one, so Active Storage purges each stored file in a job.

Most forum foreign keys to users have no `on_delete`. If a new one is added, `Forum::ResetUser` must clear it too, or deleting an account will fail. `test/commands/forum/reset_user_test.rb` runs a user with every kind of forum data through both commands.

## Private messages

`/messages` holds private conversations, separate from the forum's threads (`ConversationsController`, `app/inertia/conversations/`, `pages/Conversations/`). The code calls them conversations, to keep them apart from the AI assistant's chat messages. Admins can message anyone, and maintainers, supermentors and moderators can message each other (`Conversation.may_start?`). Nobody can message the system user or the ghost user. There is one conversation for each set of people: `participants_key` is a SHA-256 digest of their sorted user ids, with a unique index, and starting a conversation with people who already have one adds the message to it (`Conversation::Start`). Everyone in a conversation can read it and reply, and nobody can join once it has started. Messages are private, so they don't go through moderation.

- **Pages of messages.** `/messages` and `/messages/:id` send all of the viewer's conversations, newest message first (`Conversation::RetrieveForUser`). A conversation opens with its latest 50 messages, or with enough to reach a few before the first one the viewer hasn't read, up to 200 (`Conversation::RetrieveOpeningMessages`). As the reader scrolls up, the page loads earlier messages from `GET /api/v2/conversations/:id/messages?before=<id>`, with no page controls (`components/conversations/ChatMessages.tsx`). Jump to top asks for up to 500 earlier messages at once. Links between conversations leave the list out of the visit (`except`), because the list keeps itself up to date (`hooks/conversations/use-conversation-list.ts`).
- **Live updates.** Each write tells everyone in the conversation through `ConversationsChannel` (`Conversation::NotifyParticipants`). A new or edited message comes serialized for each person, and a deletion comes as the message's id, so the open conversation changes that one message without asking the server. The list asks for each conversation that changed (`GET /api/v2/conversations/:id`), at most once every two seconds (`hooks/conversations/use-conversation-updates.ts`). A change with no message, such as someone leaving, reloads the open conversation's props. When the connection drops and comes back, the page reloads the list and the open conversation, because anything sent meanwhile was lost.
- **Reading.** A message from someone else is read once it has been on screen while the tab is visible (`components/conversations/ReadingTracker.tsx`). The page saves the latest one at most every two seconds with `PATCH /api/v2/conversations/:id/reading`, which returns the conversation's unread count for the list and the unread conversations count for the profile menu. A failed save is tried again after ten seconds. The "New messages" marker stays where it was when the page opened, until the viewer replies. A muted conversation never counts as unread, in the profile menu or in the list.
- **Emails.** Each new message makes an email-only notification for everyone else who hasn't muted the conversation, so nothing shows in the bell (`Conversation::Message::SendNotifications`). The email waits ten minutes, as a bell notification's does, and goes only if by then the message still exists, the person still hasn't read it and they haven't muted the conversation (`User::Notifications::ConversationMessageNotification#email_should_send?`). The email shows the message with its spoilers hidden (see "Spoilers").
- **Rate limits.** Reading saves allow 60 a minute, and the conversations' other writes 20 (`config/initializers/rack_attack.rb`). Every request, reads included, also counts toward the site-wide 60 a minute for each user.
- **Leaving.** When someone resets or deletes their account, `Conversation::RemoveUser` deletes their messages and takes them out of each conversation. Everyone else keeps the conversation and their own messages, and the conversation takes the key of the people left, unless they already have a conversation of their own. A conversation with no messages left is deleted.
- **The automation's reads.** `GET /api/v2/conversations?updated_since=<ISO 8601 time>&limit=<up to 100>` gives the user's conversations with a message after that time, oldest message first (`Conversation::RetrieveUpdatedForUser`).
  Without `updated_since`, it starts with the user's oldest conversation.
  It returns `{ conversations, meta: { next_updated_since, has_more } }`.
  Each conversation is in the list's shape (`SerializeConversations`), with `people` (everyone in it apart from the user), `last_message_at` and `links.self`.
  To read on, the caller passes `meta.next_updated_since` as the next `updated_since`.
  A time that isn't ISO 8601 is a 400 (`conversation_invalid_time`).
  An edit doesn't move a conversation's `last_message_at`, so only new messages bring a conversation back.
  The automation then reads the messages with `GET /api/v2/conversations/:id/messages`, and only the people in a conversation can read it.
  None of the API's GET requests mark anything as read: only `PATCH /api/v2/conversations/:id/reading` moves a reading position, and `API::BaseController` skips marking notifications as read.
- **The search.** The search above the list matches the viewer's conversations in the browser. The new conversation form looks in the same list for a conversation with exactly the chosen people.

## Head tags

Every page renders `<PageHead meta={meta} />`. `Inertia::Page` builds `meta`. Each forum page object names itself with `heading`, and `Inertia::Forum::Page` makes the title from it, followed by " | Exercism". The thread list sets its own description, which names the track and exercise of their lists, and the other pages get the site's default. A list's canonical URL is its path without its query string, so `?page=`, `?order=` and the other filters don't make duplicates, and each category's, track's and exercise's list has its own. A thread page also has its breadcrumbs as a schema.org `BreadcrumbList` (`Inertia::Forum::Thread#structured_data`), which `PageHead` writes into a JSON-LD script tag. A page object defines `structured_data` to add one. Each page of a thread's posts has its own canonical URL, the thread's URL with `?page=` from the second page on, so search engines index every page's posts. A post's URL (`/<post number>`) names the page that holds the post. The breadcrumbs end at the thread's first page. Every search names `/forum/search` without its query as canonical, because a search's URL holds whatever the visitor typed. The posts aren't translated, so every page declares `english_canonical`: each locale's copy names the English URL as canonical and has no hreflang alternates, as community solutions do, and `robots.txt` keeps crawlers off the locale copies.

The sitemap lists the forum's pages by their canonical URLs, from `SitemapsController`. `/sitemap-forum.xml` has every thread list with threads in it that a signed-out visitor can see, including each track's, exercise's and language's list (`Forum::RetrieveSitemapLists`). `/sitemap-forum-threads-<n>.xml` has every page of each thread in a signed-out visitor's lists, 10,000 threads to a file (`Forum::Thread::RetrieveForSitemap`), and `/sitemap.xml` names each of these files.

## Localisation

The forum's interface is translated like the rest of the site, and the posts aren't. Rails text (page titles and descriptions, category names, API errors and validation messages) is in `config/locales/forum/` and `config/locales/api/`, and the uploaded images' validation messages are in `config/locales/models/uploaded_image.yml`, because the whole site uses them. The React components translate their text with `useAppTranslation`, with one namespace per file in `app/javascript/i18n/en/`. Numbers, dates and relative times use the page's locale (`formatCount` in `utils/forum/format.ts`, `RelativeTime`, and `localizeTimes` for the dates in posts).

Every page has a locale-prefixed URL, such as `/de/forum/t/<slug>/<id>`. The route helpers add the prefix from `Current.url_locale`, as they do everywhere. React builds the forum's links in `utils/forum/urls.ts`, which keeps the prefix of the page the visitor is on.

Every page renders on the server in its own locale, with the locale prefix on its links (see the Inertia section of `AGENTS.md`).

The forum's validation errors come with `full_messages`, whole sentences in the user's locale, which the forum shows as they are.

## Caching

Signed-out page loads of the thread list and the thread pages are cached by Cloudflare for ten minutes. Nothing purges them. Search isn't cached, because its URLs hold whatever a visitor typed, and because some categories are for one group of users, so the results depend on who is searching. An Inertia request gets JSON from the same URL as the page, and Cloudflare can't tell the two apart, so `InertiaConcern` makes every Inertia response `private, no-store`.

Because the HTML is cached, `ThreadViewBeacon` tells the server when someone views a thread. The server counts only signed-out visitors there. A signed-in visitor's view is counted the first time `ReadingTracker` saves how far they have read in the thread, so each signed-in person counts once.

`Forum::Thread::RecordAnonymousView` counts a signed-out visitor once for each thread. It keeps a row in `forum_thread_anonymous_views` for each thread and visitor (a hash of their IP address), and adds to the thread's `views_count` only when it makes a new row. Every night, `DeleteExpiredForumAnonymousViewsJob` deletes the rows that are over 24 hours old, so the table stays small, and a visitor who comes back after a day counts again.

## RSS feeds

Every page that lists threads or posts has an RSS feed at its own URL with `.rss` on the end (`Forum::FeedsController`, with the views in `app/views/forum/feeds/`).

| URL                                          | Lists                                                         |
| -------------------------------------------- | ------------------------------------------------------------- |
| `/forum.rss` and `/forum/<category>/....rss` | A list's newest threads, each with its opening post           |
| `/forum/t/<slug>/<id>.rss`                   | A thread's newest posts                                       |
| `/forum/posts.rss`                           | The newest posts across the forum (it has no page of its own) |

A list's feed takes the list's path and the same query as its page (`mine`, `status` and `filter`), so `/forum/programming/ruby.rss?status=unresolved` lists the newest unresolved threads about Ruby.
It lists threads by when they were started, newest first, and ignores `order` and `page`.
Each feed has the newest 50 items (`Forum::FEED_LENGTH`), found by `Forum::Thread::RetrieveForFeed` and `Forum::Post::RetrieveForFeed`.
Both go by id, newest first, because imported threads and posts kept Discourse's ids, which it gave out in order, and neither table has an index on `created_at`.
Each item has the post's HTML in `description`, its author's handle in `dc:creator`, the post's time in `pubDate`, and the URL of the thread (in a list's feed) or the post (in the posts feeds) as both its `link` and its `guid`.
A thread or post that the reader would see as a placeholder, such as one being checked or a deleted opening post, is left out.

A feed reader has no session, so a feed shows what a signed-out visitor sees, even when the browser is signed in, and these feeds are cached for ten minutes like the pages.
With `?token=<API token>` (the token on `/settings/api_cli`), a feed shows what that user sees, and allows the personal filters.
With a token, `watching=true` narrows the feed to the threads the user watches and the threads in the lists they watch, leaving out the threads they muted (`watched` in `Forum::Thread::Filter`).
An unknown token, or `watching=true` without a token, is a 401.
A feed with a token is never cached.

## Props and the API

A partial reload (`router.reload({ only })`) names props as the page object gives them, in snake_case (`new_thread`, `reply_draft`, `selected_track`), apart from live props, which are in camelCase (see "Live updates"). The server picks the props first and camelCases their keys after. `utils/forum/partial-reloads.ts` holds the lists that pages reuse.

`utils/forum/api.ts` sends snake_case bodies and returns camelCase results. `sendRequest` camelCases the response with `humps`, and Inertia's prop transformer (`config/initializers/inertia_rails.rb`) spells keys the same way (`contentHtml`), so a post has the same keys whether it came from a page or from the API.

## JSON endpoints

Besides the writes, other things aren't a page visit, so they have endpoints under `/api/v2/forum`: likes, saving and deleting drafts, the markdown preview, mention autocomplete, revisions, the reading position and the view beacon. `app/javascript/utils/forum/api.ts` has one function for each, and one for uploading images to the site-wide `/api/v2/uploaded_images`.

These endpoints need a signed-in user, apart from a few. Anyone who can read a post can read its edit history (`GET /api/v2/forum/posts/:id/revisions`), signed out included, as on Discourse. The view beacon counts signed-out visitors. Both return a 404 for threads in categories the user can't see, and for a deleted opening post. The quick search, the list of tracks and a track's exercises are open to everyone too.

Mention autocomplete (`Forum::SearchUsers`) matches the start of a handle, ignoring case, and lists up to 10 people, those with the most reputation first. It leaves out disabled users and the ghost user. Apart from the list of tracks, no forum endpoint is cached.

A post with earlier versions shows "Edited" and when, from its `edited_at`, with the exact time on hover. Clicking it opens `PostRevisionsModal`, which steps through the edits with the two versions side by side, or one above the other on a phone.

## The automation account's API

Exercism's own automation (a watcher that polls the forum every 3 minutes, and the translation scripts) works through the JSON API as the website's system user (user 1, `exercism-agent`). It is an onboarded user, and it uses a Bearer `User::AuthToken`.
It has every forum permission through `Forum.all_access?`, so it sees every area and can do anything a moderator can (see "Who can see and do what"). People can mention it like any other user. Everything on this page's writes is open to it. These endpoints are the ones that only the automation needs.

### Reading

All of the reads need a signed-in user, and none needs an onboarded one. Each applies the same visibility rules as the pages through the scopes `Forum::Thread.visible_to(user)` and `Forum::Post.visible_to(user)` and `Forum::Category.visible_to(user)`: a category with an audience is a 404 or missing for everyone outside it, a post waiting for Jev or a disabled author's reply is missing, a post being checked is a placeholder, and a deleted opening post is a placeholder for everyone (see "Deleting posts and threads"). Like every forum endpoint, they are never cached.

| What       | Endpoint                                                                                           | Response                                                              |
| ---------- | -------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------- |
| New posts  | `GET /api/v2/forum/posts?since=<post id>&limit=<up to 100>&edited_since=<ISO 8601 time>`           | `{ posts, meta: { next_since, has_more } }`                           |
| Threads    | `GET /api/v2/forum/threads?category=<key or path>&locale=&order=oldest&page=&per_page=<up to 100>` | `{ threads, meta: { current_page, total_count, total_pages } }`       |
| One thread | `GET /api/v2/forum/threads/:id?page=&per_page=<up to 100>`                                         | `{ thread, posts, meta: { current_page, total_count, total_pages } }` |
| Categories | `GET /api/v2/forum/categories`                                                                     | `{ categories }`, the tree that `Forum::SerializeCategories` makes    |

Each post in `posts` is a `Forum::SerializePost` (`id`, `thread_id`, `number`, `author`, `reply_to_post_number`, `content_markdown`, `content_html`, `likes_count`, `revisions_count`, `is_resolution`, `created_at`, `edited_at`, `is_deleted`) with a `thread` added (`Forum::SerializeFeedPost`): its `id`, `title`, `slug`, `category` (with its `parent`), `track_slug`, `track_icon_url`, `exercise_slug`, `exercise_icon_url`, `locale`, `is_locked`, `is_pinned` and `url`.
The thread in `GET /api/v2/forum/threads/:id` has `locale` and `locale_name` too.

The posts feed gives posts with an id greater than `since` (0 if it is missing), oldest first, at most `limit` of them (100 at most). It holds back posts written in the last minute (`Forum::Post::RetrieveFeed::SETTLE_TIME`). Postgres gives out ids as posts are inserted, so a post can commit after one with a higher id, and the cursor would otherwise pass it before it appeared. To read on, the caller passes `meta.next_since`, the id of the last post returned, as the next `since`. When there is nothing new, `posts` is empty and `next_since` is the `since` that was sent. `has_more` says whether another page follows.

Edits show up in the feed's `edited_at`. `edited_since` limits the feed to posts edited after a time, and it pages with the same `since` cursor, so the watcher can keep its own `since` and ask `?edited_since=<last poll time>` as well. A deleted post leaves the feed, so the watcher notices a deletion when it rereads the thread.

The thread's `posts` come in post number order, in the same shape as the feed.

`since=latest` returns no posts, and its `meta.next_since` is the highest post id the feed would return to the caller now (0 if there is none), with `has_more` false.
It leaves out posts still in the feed's settle time, so the feed returns them on the next poll.
The automation uses it to start reading from now without paging through the forum's history.

The list of threads gives every thread the user can see, each in the shape of the thread in thread show (`Forum::SerializeThread`), with no posts.
`category` is a key such as `support_translation` or a path such as `support/translation`, and a parent category includes its subcategories' threads.
Without `category`, it lists every category the user can see.
A category that doesn't exist, or that the user can't see, is a 404 (`forum_category_not_found`).
The threads are sorted by their latest post, newest first, and `order=oldest` sorts them oldest first.
Pinned threads sort like any other.
Paging oldest first never misses a thread, because a thread with a new post moves to the end.

### Searching

`GET /api/v2/forum/search?q=&after=&before=&category=&track=&locale=&page=&per_page=<up to 50>` runs the page's search (`Forum::Thread::Search`), and reads `q` with the same filters (see "Search syntax") and returns `{ results, meta: { current_page, total_count, total_pages } }`. Each result is the post that best matched the query, in the shape of the posts feed (the thread is in `thread`). Like the page, it never searches a deleted opening post. It searches only the categories the user can see, and a `category` the user can't see is a 404. `category` is a category path such as `programming/ruby`, and `track` is a track slug. A category or track that doesn't exist is a 404.
`locale` is a Translation language such as `pt-BR`, and any other value is a 400 (`forum_invalid_locale`).

`after` and `before` are dates written YYYY-MM-DD (anything else is `forum_invalid_date`, and the search page ignores it), in UTC. `after` is the start of that day and `before` is the start of that day too, so the search includes the `after` day and stops before the `before` day (`before=2026-12-05` ends at the end of 4 December). They keep the posts written in that period, and the threads whose title matches and which were started in it. A thread whose opening post is older still matches on a later post in the period, and the result is that later post. The search page has no separate `after` and `before`: it takes them in `q` (`after:2026-12-01`), and the API's two parameters narrow whatever `q` says.

Search uses Postgres full-text search. `forum_threads` and `forum_posts` each have a stored generated column, `search_vector`, built from the title and from `content_markdown` with the `english` configuration (`Forum::SEARCH_CONFIG`), and a GIN index on it. Postgres keeps the columns up to date, so nothing in Rails writes them, and both models list `search_vector` in `ignored_columns` so that no query loads it. `Forum::Thread::Search` reads the query with `websearch_to_tsquery`, so every word must be present, `"a phrase"` must appear as written, `or` allows either word and `-word` leaves out a match. The words can be left out when there are filters. A negated word only counts within the text it is in, so `-word` in the title leaves out a title that has it, and a thread can still match through a post. A thread's score is the `ts_rank` of its title, counted twice, plus the `ts_rank` of each matching post.

`ts_rank` reads each match's whole `search_vector`, and a common word such as "test" matches thousands of posts, so relevance (the default order) scores only the newest matches. Among the threads that meet the filters, it takes the 100 newest posts that match and the 100 newest titles that match (`Forum::Thread::Search::MAX_SCORED_MATCHES`), adds up each thread's scores and sorts. The results, their count and their pages are the threads those matches belong to, so a search for a common word finds at most 200 threads in relevance order (400 with the matches on the start of the last word, described below). The other orders (`order:latest`, `oldest`, `likes` and `views`) don't score anything and list every thread that matches, with the full count. "Newest" goes by `id`, so Postgres can read back through the primary key from the newest post until it has 100, without reading every match. New posts get ids in the order they are written. Posts imported from Discourse were numbered topic by topic, so for them id order is only roughly newest first. For a rare word, Postgres uses the GIN index and sorts the few matches.

The last word of a search also matches longer words that start with it, because the person may still be typing it.
So `fun` finds "fun", "function" and "functional", and `programmin` finds "programming".
`Forum::Thread::BuildPartialWordCondition` builds this condition: the row has every other word, found as above, and a word that starts with the last one.
The `search_vector` columns can't answer that, because `english` stores "programming" as `program`.
Two more GIN indexes hold the unstemmed words: `to_tsvector('simple', title)` on `forum_threads` and `to_tsvector('simple', content_markdown)` on `forum_posts`.
The last word counts only as typed if it has fewer than three letters or digits in a row, is in quotes, is left out (`-word`) or is a filler word such as "the".
In relevance order, the 100 newest posts and the 100 newest titles that match this way join the scored matches.
Threads with the whole word always come first.
The rest are ordered by how many of these matches they have, with a title counted twice, and then by their latest post.

`Forum::Thread::RetrieveSearchMatches` picks the post with the highest rank in each thread for the snippet.
If no post in the thread has the whole word, it picks the latest one with a longer word.

The `english` configuration stems words, so "locks" finds "lock", and it drops only English filler words such as "the", "how" and "to". It keeps the names of languages such as "go", "c", "r" and "d". A query made only of filler words has an empty query and finds nothing. `simple` would keep the filler words, but then a query such as "how to loop in go" would only match threads that contain every one of those words, and "loops" would not find "loop". To change the configuration, a migration drops and re-adds both columns, which rebuilds their indexes.

### Looking after threads

`PATCH /api/v2/forum/threads/:id` is for moderators only (see "Writes"). With `locked: true` it locks the thread, so that only moderators can reply or edit in it, and `locked: false` unlocks it. With `pinned: true` it pins the thread, which then sorts first in the list of the category it is in, and `pinned: false` unpins it.
A pin only counts in that list, so a thread pinned in an area sorts by its latest activity in its parent's "All areas" list.
All threads mixes every category, so there a pinned thread sorts by its latest activity like any other.
It does not change the other keys, and locking or pinning a thread that already is leaves its time alone.
The same endpoint sorts a thread (`category_id`, `track_slug`, `exercise_slug`, `locale`).

### Rate limits

Moderators have none of the forum's own limits. `API::Forum::BaseController` skips the named `rate_limit_for_user` limits (threads, posts, edits, deletes and the rest) for them, and the Rack::Attack throttle on the forum's non-GET routes skips them (`Rack::Attack::Request#forum_moderator?`, which looks up the Bearer token's user for forum routes only). The reason is that moderators are trusted, and the automation account is one of them. A translation round replies to many threads at once. The site-wide limit of 60 requests a minute for each user (`UserRateLimitConcern`) and the throttles outside the forum still apply to moderators, and so does the limit on uploading images (20 in 10 minutes), because that endpoint isn't the forum's. The watcher polls once every 3 minutes, so it is far under them.

## The layout

Every forum page and component must work at phone, tablet and desktop widths. Check new UI at each width before it ships: nothing may overflow the screen, and side-by-side layouts stack on a phone.

The forum has its own palette in the light themes. `layout/ForumTheme.module.css` sets it by replacing some of the website's colour variables inside the layout and the composer modal. The dark themes keep the website's colours.

Every page sets `layout = ForumLayout`, a function declaration, as "Inertia pages" in `AGENTS.md` requires. Inertia keeps `ForumLayout` mounted between pages. It holds the reply dock, the new-thread modal and the toasts, which show at the bottom center of the window, or just above the site footer while it is in view (`useToastOffset`).

## Keyboard shortcuts

The forum has the same keyboard shortcuts as Discourse, from `useForumShortcuts` (`hooks/forum/use-forum-shortcuts.ts`), which `ForumLayout` calls.
Pressing `?` lists them in `layout/ShortcutsModal.tsx`, which also has a switch that turns the others off, kept in `localStorage`.
They do nothing while the reader is in a field or the composer, or while a modal is open.

`j` and `k` move the browser's focus through the elements marked `data-shortcut-item` (the thread rows, search results and posts), and the selected one is the one with the focus.
The keys that act on a thread or post click the button or link marked with `data-shortcut`, such as `data-shortcut="like"`, so they follow its rules about who can use it.
If the button isn't on the page, the key does nothing.
`.` presses Show on the bar that says a thread list has new or updated threads (see "Live updates").
To add a shortcut, bind it in `useForumShortcuts` and list it in `ShortcutsModal`.

`g` then `j` or `k` opens the next or previous thread in the last thread list the reader had open, at the post its row links to, as on Discourse.
The hook remembers that list's threads while the forum stays open, and `u` uses the same record to go back to the list.
On the list itself, or on a thread that isn't in the list, these keys open the list's first thread.
If the reader hasn't opened a list since the forum loaded, they do nothing.

`Shift+l` asks the server how far the reader has read the thread (`GET /api/v2/forum/threads/:id/reading`) and goes to the first post after that.
If the post is on this page, it scrolls to it and selects it, and otherwise it visits the post's URL, which shows the page that holds it.
Once everything is read, it goes to the last post.

`Shift+c` puts the focus back in the reply dock's editor, with the cursor where it was, as Discourse's "Return to composer" does.
It sends `requestEditorFocus` (`utils/forum/editor-focus.ts`), because CodeMirror must take the focus itself to keep its cursor.
If the dock is closed, it does nothing.

## Rendering posts and messages

The site has one markdown parser, `Markdown::Parse`. Forum posts and private messages are written by anyone, so they render through two commands built on it, which store the result in each record's `content_html`:

- `Markdown::ParseForForum` renders forum posts. `Forum::Post` calls it whenever a post's markdown changes, and the composer's preview endpoint calls it too. `Forum::Post::Create` renders the post before it locks the thread, so the lock is held only briefly.
- `Markdown::ParseForConversations` renders private messages. `Conversation::Message` calls it whenever a message's markdown changes, and the New conversation preview (`POST /api/v2/conversations/markdown/preview`, `API::Conversations::MarkdownController`) calls it too.

Both parse with `strict: true`, which adds the strict scrub (`Markdown::Parse::StrictScrubber`) after the site's usual one, and never embeds videos, so a video link stays a link. Only code keeps a class (its `language-*`), and every `style`, `data-*` attribute and event handler goes, as do forms, iframes, scripts and style elements. Both commands add math (see "The composer") and show other sites' images as links (see "Images from other sites"). Both show emoji and track shortcodes (see "Emoji and track shortcodes"). Both show page titles in place of bare links (see "Link titles"). Both turn `[spoiler]` markers into spoilers (see "Spoilers"). Both close a code block left open at the first line of code that ends in its fence, so ` puts 42``` ` keeps `puts 42` as the last line of code (`Markdown::CloseTrailingFences`). Many imported posts close their code that way, and markdown would otherwise run the block to the end of the post. A block closed by a fence on a line of its own is left alone. Only forum posts link @mentions (`Forum::Post::RenderMentions`). Links get `rel="nofollow"`. Post headings start at `<h2>` and message headings at `<h3>`, without ids. Mentoring and the rest of the site use plain `Markdown::Parse`.

When the rendering rules change, `bin/rails forum:rerender_posts` and `bin/rails messages:rerender` render every post's and message's stored HTML again. Neither changes `updated_at`.

## Emoji and track shortcodes

Posts, messages and thread titles can hold Discourse-style shortcodes.
An emoji shortcode such as `:rocket:`, `:slight_smile:` or `:+1:` shows as the emoji.
A track shortcode, `:lang-<track slug>:` such as `:lang-ruby:`, shows as the track's icon (`Track#icon_url`) at the size of the text, with the track's title as its alt text and tooltip.
Every active track has one.
Only known shortcodes change, so `:not_an_emoji:`, `:lang-nope:` and `Foo::x::Bar` stay as written.
A shortcode must start the text or follow a space or a character other than a letter, digit or colon, and shortcodes written together (`:tada::rocket:`) all change.
Discourse wrote a skin tone after the name (`:wave:t3:`), and that works too.
The stored markdown and the stored title keep the shortcodes, so changing the table changes what old posts show once they are rendered again.

`config/emoji.json` maps each shortcode name to its emoji.
It was generated once from GitHub's gemoji (`db/emoji.json`, MIT licence, kept in the file's `licence` key), with the names Discourse uses that gemoji lacks, such as `slight_smile` and `nerd`.
Ruby (`Markdown::ReplaceShortcodes`) and the composer's autocomplete (`utils/forum/emoji.ts`) both read it.
`Markdown::RetrieveLanguageIcons` gives each active track's title and icon by slug from `Rails.cache`, so rendering doesn't query the tracks.
Saving a track clears it, and it expires after an hour so that a newly drawn icon replaces the fallback.

`Markdown::RenderShortcodes` changes the shortcodes in a post's or message's HTML, as the last step before math goes back in.
It leaves code spans, code blocks and attributes alone, so a link's address keeps its shortcode.
It runs after the strict scrub and after `Markdown::LinkRemoteImages`, so the track icons keep their `lang-icon` class and stay images.

A thread's title is plain text, not markdown.
`Markdown::ParseForumTitle` escapes it and changes its shortcodes, and `Forum::Thread` stores the result in `title_html` whenever the title changes, including in the Discourse import.
Lists, the thread's heading, search results and the Move posts search show `titleHtml` through `components/forum/common/ThreadTitle.tsx`.
Places that only take text, such as the page's `<title>`, the breadcrumbs' structured data and moderation notes, use `Forum::Thread#title_text`.
It has the emoji and drops track shortcodes, with any doubled spaces tidied.
The slug comes from the title as written, so `:rocket:` gives `rocket` in the slug.

In the composer, typing `:` and two characters outside code (such as `:ro`) opens `EmojiMenu` below the `:`, with up to eight emoji and tracks that match.
Names that start with what was typed come first, an exact match before the others, then tracks by slug, then names with a later word that matches.
Typing `:lang` offers only tracks.
Arrow keys, Enter, Tab and Escape work as in the mention menu, and so does the mouse.
Choosing one inserts its shortcode and a space (`:rocket: `), as choosing a mention inserts the handle, and the preview shows the emoji.
The composer gets the tracks from `useForumTracks`, as the track pickers do.
The emoji and mention menus render in a portal on the page's body (Floating UI), so a long menu never makes the composer scroll.
Each opens below the `:` or `@`, or above it if there's no room below.

## Footnotes

The strict scrub drops every `id`, except on footnote elements: the `fn-*` id on a note's `<li>` and the `fnref-*` id on a reference's `<a>`. Those ids, and the `#fn-*` and `#fnref-*` links to them, get a prefix such as `user-content-3f2a9c1b-`, so a post can't take an id that the page uses itself. The middle of the prefix comes from a hash of the post's HTML, so two posts on one page don't share footnote ids.
The links are plain links, which the browser follows itself.
Inertia sees the new hash and scrolls the same element into view again, so both jumps land in the same place.
`MarkdownContent.module.css` gives each id a `scroll-margin-top`, so a jump stops below the sticky site header, and highlights the note or number jumped to (`:target`).
The scrub removes the renderer's `footnotes` class, so the CSS finds the notes as a `section` holding a list with ids.
It also sizes `sup` itself, because the site's `.c-textual-content` would make a footnote's number full size.
The renderer's ↩ back link gets a text variation selector (U+FE0E), because without it some fonts draw ↩ as a large emoji.

The strict scrub also removes `<audio>`, `<video>`, `<source>` and `<track>`, and keeps `src` only on `<img>`, so a post or message can't make the reader's browser load anything from another site (images from other sites are links until they are copied, see "Images from other sites"). Links written as HTML get `rel="nofollow"`, as markdown links do.

## Sorting tables

Readers can sort a table in a post or a message by clicking a heading in its header row, as on Discourse.
`addTableSorting` in `utils/forum/sortable-tables.ts` makes each heading a button, working on the HTML, so the server renders the buttons too.
A heading with a link in it stays as it is, because a link can't go inside a button.
The first click sorts the column A to Z and the next Z to A, comparing each cell's text with `Intl.Collator` so that numbers sort by value.
The sort is stable, so rows that tie keep their order: to sort by two columns, click the second one first.
Each click moves the rows in the page, and `aria-sort` on the heading says which way it is sorted. The heading keeps its up-and-down arrows, and the one for the direction turns dark.
Nothing is saved, so a reload, or a change to the post, shows the table in its written order again.

## Spoilers

Posts and messages have two kinds of spoiler. A `<details>` block is a collapsed card, and `MarkdownContent` gives one with no summary of its own a "Spoiler" summary (`addSpoilerSummaries`). The other kind hides text behind `[spoiler]` and `[/spoiler]`, the syntax Discourse used, so imported posts keep their spoilers, and shows it blurred until the reader clicks it.

The markers ignore case. Within a line they make an inline `<span class="spoiler">`. Markers on lines of their own, such as around a code block, make a `<div class="spoiler">` around everything from one to the other. A `[spoiler]` at the end of a line of text (`Hello [spoiler]`) and a `[/spoiler]` at the start of one (`[/spoiler] more text`) count as markers on lines of their own, as on Discourse, so imported posts that write them that way keep their spoilers. Markers on lines of their own make a block only when they pair up. A marker with no partner stays in its paragraph, so `[spoiler]text` with `[/spoiler]` on the next line makes an inline spoiler, as it did on Discourse. Markers in code, escaped markers (`\[spoiler]`) and markers with no partner at all stay as text. As on Discourse, a spoiler's `[/spoiler]` ends the spoiler even inside a fenced code block left open: `Markdown::SeparateSpoilerMarkers` puts a closing fence before it and reads the markdown again. `Markdown::ParseForForum` and `Markdown::ParseForConversations` do this in two steps. Before the markdown renders, `Markdown::SeparateSpoilerMarkers` turns each marker of a pair on lines of their own into a heading that holds a private-use character and the marker, so markdown gives the marker a block of its own and leaves the blocks between the markers alone. It puts a private-use character after the bracket of each escaped marker, so the marker stays as text, and `Markdown::RenderSpoilers` takes it out again. After the strict scrub, `Markdown::RenderSpoilers` pairs the markers and swaps each pair for a spoiler's opening and closing tags, so an author can't make a spoiler with HTML. It pairs a marker only with one of the same kind (inline or on its own line) in the same element, so every tag it opens is closed in the same element. The composer's preview comes from the same commands, so it shows spoilers as the saved post will.

A hidden spoiler is blurred, and is a button named "Reveal spoiler" (`role`, `tabindex` and `aria-label`), so a screen reader doesn't read out what it hides. The saved HTML has the `role` and `tabindex`, and `MarkdownContent` adds the `aria-label` in the reader's language (`labelSpoilers` in `utils/forum/spoilers.ts`). A click, Enter or Space reveals it by removing those attributes (`MarkdownContent`), and the first click doesn't follow a link inside it. Search excerpts and the answer box's excerpt leave out both kinds of spoiler, as they leave out code blocks (`Forum::Post::Excerpt` on the server, `utils/forum/excerpt.ts` in the browser). Emails hide both kinds of spoiler too. Each email that shows a post or a message (the new-message email and the forum's new-thread, new-post and mention emails) puts its HTML through `Markdown::HideSpoilers` (`NotificationsMailer#email_safe_html`), which swaps each spoiler and `<details>` block for "(spoiler hidden, view it on Exercism)", so the reader opens Exercism to see it. The new-message email's plain-text part is made from that HTML, with each link's address after its text.

## Images from other sites

A post can take an image from another site (`![](https://elsewhere/x.png)` or an `<img src>`). Until we have a copy, the post shows that image as a link, so the reader's browser never calls the other site (`Markdown::LinkRemoteImages`, run by `Markdown::ParseForForum`). A private message shows it as a link in the same way (`Markdown::ParseForConversations`), and nothing copies a message's images, so they stay links. After a post is created or edited, `Forum::Post::CopyRemoteImages` runs in a Sidekiq job on the `background` queue. It downloads each image (up to 10 a post) with `UploadedImage::FetchRemote`, saves it with `UploadedImage::Create` (so SVGs become PNGs and the usual size and type limits apply), and rewrites the post's markdown and HTML to the image's URL. The rewrite makes no revision and leaves `edited_at` alone. The markdown can spell an address in several ways (`HTTPS://Host:443/`, `<a b.png>`, `a\(1\).png`, `&amp;`, a reference definition), and the job matches them all. If it can't find an address in the markdown, it doesn't download the image. If an image can't be copied, the markdown keeps the original address and the post keeps showing a link. Each copy keeps the address it came from in `uploaded_images.origin`. If the post's author already has a copy of that address, the job uses it and downloads nothing, so editing a post, or an edit that arrives while the job is copying, never makes a second copy.

`FetchRemote` guards against server-side request forgery, with the guards in `FetchFromPublicWeb`, which `LinkTitle::FetchRemote` shares (see "Link titles"). It allows only http and https on ports 80 and 443. It resolves the host and refuses any address that isn't public (private, loopback, link-local such as the cloud metadata address, shared, multicast and reserved ranges, and IPv4 addresses written inside IPv6). It connects to the address it checked, and applies the same checks to each of at most 3 redirects. It has timeouts, a size cap while the body streams in, and a content type check.

## Link titles

When a post or a message links to a page with a bare address, such as `https://exercism.org/tracks/bash` written on its own, the link shows the page's title in place of the address.
The link still goes to the same address.
A link whose text the author wrote, as in `[my solution](https://...)`, keeps that text.
`Markdown::ShowLinkTitles` does this as the last step of `Markdown::ParseForForum` and `Markdown::ParseForConversations`, so a title never turns into an emoji, a mention, math or a spoiler.
`Markdown::RetrieveBareLinks` finds the links that show their own address.
Titles are set as text, so the HTML escapes them, and each is cut to 150 characters.

An Exercism page's title comes from our own data, with no fetching (`Markdown::RetrieveExercismLinkTitles`).
It knows tracks, exercises, published solutions, profiles, docs pages and forum threads, with or without a locale in the path.
A link to an imported thread's old address on Discourse (`https://forum.exercism.org/t/<slug>/<id>`) shows the thread's title, because imported threads keep their ids.
Only pages that everyone can see get a title, so a link to a thread in the moderators' categories or to an unpublished solution shows its address.
The titles are worded as the pages' own `<title>`s, such as "k8s3dnih9's solution for Conway's Game of Life in Bash on Exercism", and are always in the default locale, because the stored HTML is the same for every reader.
The composer's preview shows these titles straight away.
If a track, exercise or thread is renamed, the posts that link to it keep the old title until they are rendered again.

Another site's title is fetched after the post or message is saved.
`Forum::Post::Create`, `Forum::Post::Update`, `Conversation::Message::Create` and `Conversation::Message::Update` queue `LinkTitle::FetchForContent` on the `background` queue if the markdown has an address in it.
The job fetches the title of up to 10 bare links (`LinkTitle::Fetch`), then renders the post's or message's HTML again with `render_content_html!`, which leaves `updated_at` alone.
Readers see the title the next time they load the page, because nothing tells open pages about it.
Until then, and in the preview, the link shows its address.

`link_titles` keeps each address's title with the time it was fetched, so many posts can link to one page and the page is fetched once.
A fetch that found no title is kept too, with no title.
A title is fetched again after 30 days, and a failure after a day.
If a page that had a title can't be read the next time, it keeps the old title.
Rendering reads this table and never fetches.
Addresses over 2,000 characters and our own sites are never fetched.

`LinkTitle::FetchRemote` reads the title.
A HEAD request doesn't return the title, so it makes a GET and stops reading after the first 64KB.
It takes the page's `og:title`, or else its `<title>`.
Anything that isn't HTML has no title.
It has the same guards as copying images (see "Images from other sites"), because both inherit from `FetchFromPublicWeb`.
The page's images and other files are never loaded, by us or by readers' browsers.

Nothing fetches other sites' titles for posts and messages saved before link titles existed.
`bin/rails forum:rerender_posts` and `bin/rails messages:rerender` give them the Exercism titles, and any other titles already fetched.

## The composer

`components/forum/composer/Composer.tsx` writes new threads, replies and edits. Its `target` says which.

Every composer has the same editor. The preview is in the editor's box (`EditorBox`), beside the text or behind Markdown and Preview tabs, and the line between them can be dragged. Both choices are kept in `localStorage`. A screen under 960px always has the tabs.

- **Replies** open in `ReplyDock`, docked to the bottom of the screen, when someone clicks Reply. Every reply starts empty, with no @mention, as on Discourse. A reply to a post is headed "Reply to" its author. "Reply to this thread" and the opening post's Reply are headed "Reply to this thread", and the reply isn't linked to a post. The dock's footer links to the mentoring docs' Markdown guide, and Cancel closes it and keeps the draft. It stays open across forum pages, and its height is kept in `localStorage`. `hooks/forum/use-reply-dock.ts` holds which thread and post it replies to, and loads the draft with a partial reload of the thread page's optional `replyDraft` prop. After a reply, the page adds the post itself (see "Updating the thread page") and scrolls to it.
  On a phone (640px or under) the dock fills the part of the screen above the keyboard (`useFitToVisualViewport`), and the page behind it doesn't scroll.
  `FloatingOverlay` locks the page, and puts it back where it was afterwards.
  The editor's text is 16px there, because iOS zooms the page in when smaller text takes the focus.
  The dock's header has a Minimise button, which shrinks it to a bar at the bottom of the screen with the dock's title and Maximise, so the reader can scroll the thread.
  Tapping the bar, Reply, Edit, Quote or `Shift+c` brings the dock back (`isMinimised` in `useReplyDock`).
  The composer stays mounted behind the bar, so the text, the cursor and the undo history are kept.
- **New threads** open in a full-screen modal over the current page, without changing the URL. `hooks/forum/use-new-thread-modal.ts` loads the categories and draft with a partial reload of the optional `newThread` prop, which every forum page has.
- **Edits** open in the same dock from the post's Edit button, and have no draft. Closing the dock, or opening it for another post, asks before it discards changes.
- **Track and exercise** pickers show only for a category about tracks, and the **language** picker only for Translation.
  All of them are optional.
  If someone chooses a track and then switches to a category without a track filter, the new thread has no track (`publish` in `composer/composer-target.ts`).
  `/forum/new?locale=<locale>` prefills the language, and a language's list starts its new threads with it.
  A draft keeps the language too.
  The exercise picker lists the exercises of the chosen track, which `hooks/forum/use-track-exercises.ts` fetches once for each track, and choosing another track clears the exercise. `/forum/new?track=<slug>&exercise=<slug>` prefills both, so that a track's or an exercise's page can link to a new thread about it. Once the tracks arrive, the track picker clears a slug that isn't offered (`dropUnlisted`), and the exercise with it. A draft keeps the slugs.
- **As a page**, at the reply URL, for a direct visit or a link opened in a new tab. `/forum/new` goes to the thread list and opens the new-thread modal over it.

`useDraft` saves what is typed a second after typing stops, and sends any unsaved change when the page closes. Publishing deletes the draft on the server. Each user keeps up to 50 drafts (`Forum::Draft::MAX_PER_USER`). When a new draft would go over that, `Forum::Draft::Save` deletes the ones saved longest ago.

`MarkdownEditor` loads the editor (`CodeMirrorEditor`) as its own chunk the first time a composer opens, so forum pages load without CodeMirror. Pointing at or focusing a Reply or New thread link starts the load early (`preloadMarkdownEditor`). Until it arrives, the composer shows the editor's frame with the text in it, and if the chunk can't load it offers to try again. The editor is CodeMirror 6 (the website's code editor uses it too) with `@codemirror/lang-markdown`, so the author sees markdown highlighted as they write it: bold text is bold and the markers are dimmed (`composer/markdown-highlight.ts`). It has undo and redo, image uploads (paste, drop or the Image button), @mention autocomplete, and Enter carries a list or quote on. Its toolbar (`EditorToolbar`) is a row of icons. A button shows as pressed while the cursor is inside its format, and clicking a pressed button removes that format from around the cursor, wherever the cursor is inside it, so the pressed state and the click always agree. Bold, italic, inline code, links and code blocks are found in CodeMirror's syntax tree (`removeFormat` in `CodeMirrorEditor`): removing a link keeps its text and drops the URL, and removing a code block keeps the code. The parser sees `<details>` and `</details>` as separate HTML blocks, so `findDetailsBlock` pairs the tags in the text, and turning Details off keeps the summary and body as paragraphs, dropping the untouched placeholders. Quote and List remove their prefix when every selected line has it. So clicking any button twice gives back the text it started with. Bold, italic, code and links leave any spaces at the ends of the selection outside their markers (`trimSelection`), because markdown doesn't close `**` after a space, and a double-click or a drag often takes in the space after a word. The text operations are pure functions in `utils/forum/markdown-editing.ts`, and the editor applies each result as one CodeMirror change, so it can be undone. `MarkdownPreview` shows the server's render (`POST /api/v2/forum/markdown/preview`, `Markdown::ParseForForum`), so the preview matches the saved post exactly, with @mentions linked, math, footnotes and other sites' images as links. It asks for a render 500ms after typing stops, and at once for the text a composer opens with. The last render stays on screen until the next one arrives, so the preview never blanks. Responses can arrive out of order, so each request is numbered and a response older than the one on screen is dropped. A failed request (a 429, for example) leaves the last render, and the next edit tries again. The endpoint allows each user 120 requests a minute, which is one every 500ms. The New conversation form uses the same `MarkdownPreview` with its own `renderMarkdown`, which calls the messages' preview endpoint (same allowance), so its preview matches the sent message.

If someone pastes 10 lines or more (`LARGE_PASTE_LINES`), outside a code block, `LargePasteModal` asks how to paste it: as it is, in a code block, or in a code block inside a spoiler.
Long pastes are nearly always code, and code pasted as plain text loses its spacing.
The text goes in exactly as it was pasted (CodeMirror never turns quotes into smart quotes).
`insertCodeBlock` gives the block lines of its own and a fence longer than any in the text.
Closing the modal pastes nothing.

The editor uploads images to `POST /api/v2/uploaded_images`, which the whole site shares, and inserts the Markdown that comes back. "Uploaded images" in `AGENTS.md` describes the model behind it. Images can be PNG, JPEG, GIF, WebP or SVG. An SVG can hold script, so `UploadedImage::Create` turns every SVG into a PNG and stores only the PNG. It treats a file as an SVG if its type or name says so, or if its content starts with `<`. Any other file must have the content of a PNG, JPEG, GIF or WebP image, whatever its type and name say. `UploadedImage::ConvertSVG` does the conversion by running `rsvg-convert` as a child process, because Active Storage blocks libvips' SVG loader in the Rails process. It passes the SVG on stdin, so librsvg loads only `data:` URLs and ignores every other image or file reference. If the SVG is malformed, or rsvg-convert takes over 10 seconds or makes a PNG over 5MB, the upload fails, and the composer shows the reason. Production installs `rsvg-convert` from `librsvg2-bin`, and on macOS it comes from `brew install librsvg`.

The toolbar's Details button wraps the selection in a collapsible `<details>` block. Its Spoiler button wraps it in `[spoiler]` and `[/spoiler]` (see "Spoilers"): inline within a line, and on lines of their own around a selection of several lines. Markdown has no spoilers, so `findSpoiler` pairs the markers in the text, as `findDetailsBlock` does for Details. Its Date button inserts a `<time datetime>` in UTC, with readable UTC text inside (`utils/forum/local-time.ts`). The strict scrub keeps the `datetime` if it is a valid ISO 8601 date or date-time. The server renders the UTC text, and `MarkdownContent` rewrites it in the reader's locale and time zone in an effect, after hydration.

A post or a private message can hold math written as `[math]...[/math]`, such as `[math]\frac{1}{2}[/math]`, and the page draws it with KaTeX. The forum has no `$...$` or `$$...$$` math, because `$` is common in code. Markdown would turn the TeX's `*` and `_` into emphasis and drop its backslashes, so `Markdown::ExtractMath` swaps each expression for a token (a number between two private-use characters) before the markdown is rendered, and `Markdown::InsertMath` swaps each token back in the HTML after the scrub. A token in a tag, such as a link's address, goes back to the text the author wrote. `Markdown::RetrieveCodeRanges` finds the code and raw HTML that both math and spoiler markers leave alone. `ExtractMath` goes through the text once, so a post full of unclosed `[math]` renders in linear time. Math in code and in raw HTML blocks stays as written, as does `\[math]`, and an expression can't contain a blank line. An expression that is a paragraph on its own becomes `<pre data-math="display">`, and any other becomes `<code data-math="inline">`, so the stored HTML has the TeX as text. Readers without JavaScript see it as code, and search excerpts treat it as code: they leave out display math and show inline math as its TeX. The scrub removes any `data-math` a post writes itself. In the browser, `MarkdownContent` draws each expression in its place (`utils/forum/math.ts`), on the forum's pages and the messages pages alike. KaTeX and its CSS are about 290KB before compression, so they load with a dynamic import (`utils/forum/katex.ts`) only on a page with math, and they must never go in the main bundle or the composer chunk. KaTeX runs with `trust: false`, so no command can add a link, class, style or image, with `maxSize` at 10em and `maxExpand` at 500. A post or message draws at most 20 expressions of up to 500 characters each, and none that defines a macro (`\def`, `\newcommand`, `\let` and the like), because a macro can copy its argument many times over and turn a few hundred characters into megabytes of HTML. Without macros, the longest allowed expression draws in about 20ms.
`ExtractMath` applies these limits on the server, and `InsertMath` shows any other expression as its TeX in plain inline code (`<code>`, with no `data-math`), as an expression that KaTeX can't draw shows.
`math.ts` checks them again for HTML rendered before the limits. An expression that KaTeX can't draw shows its TeX with KaTeX's message after it. KaTeX's version is pinned. Upgrade it whenever it has a security advisory.

A ` ```mermaid ` block renders on the server as an ordinary code block, so readers without JavaScript see its source.
In the browser, after hydration, `MarkdownContent` draws each diagram under its source and hides the source behind a "Show source" button (`utils/forum/mermaid-diagrams.ts`).
Mermaid is about 1MB, so it is loaded with a dynamic import only on a page with a diagram, and it must never go in the main bundle or the composer chunk.
It runs with `securityLevel: "strict"` and no HTML labels, and its `secure` list stops a diagram's own directives or frontmatter changing those settings or the theme.
A post draws at most 10 diagrams of up to 10,000 characters each, and the rest stay as code.
The diagrams use Mermaid's `default` theme in the light theme, `neutral` in sepia and `dark` in the dark theme, each with some colours of our own (`MERMAID_THEMES`), and they are drawn again when the reader changes theme.
The accessibility dark theme inverts a light page, so it uses the light theme's diagrams.
On a narrow screen a diagram shrinks to 75% of its full size at most, so its text stays readable, and then scrolls sideways in its box.
A diagram that can't be drawn shows Mermaid's message under its source.
Each diagram is an image named by its `accTitle` and `accDescr`, or by its type.
When the composer's preview changes a diagram, the last drawing stays on screen until the new one is ready, and fades if that takes more than a moment.
Drawings are cached by source and theme, so an edit elsewhere in the text doesn't draw them again.
Upgrade Mermaid whenever it has a security advisory.

## Deleting abandoned images

An author can upload an image to the composer and never post it, or take it out of a draft. To find these images, `Forum::Post` and `Forum::Draft` include `UsesUploadedImages`, which records the images each one shows in `uploaded_image_references`, as Discourse does with its upload references. Each row names the image and its referencer (a post, a draft, or anything else that includes the concern).

- Whenever a post's or a draft's markdown changes, its `after_save` calls `UploadedImage::UpdateReferences`. That adds a row for each image in the text and destroys the rows for images the text no longer has. An image counts wherever its address appears, in an image, a link or a code block. `UploadedImage.in_text` finds them by the signed blob id in each address, so a made-up address counts for nothing.
- A post's references include the images in its revisions (`Forum::Post#uploaded_images_markdown`), so an image edited out of a post still shows in its edit history.
- `Forum::Post::CopyRemoteImages` records the post's references again after it rewrites the post.
- `uploaded_images.unreferenced_at` is set when the image is created, and again whenever one of its references is destroyed (`UploadedImage::Reference`'s `after_destroy`). That happens when a draft is saved without the image, and when a draft is discarded or published. Code that deletes drafts or posts uses `destroy` or `destroy_all`, because a referencer has no foreign key to delete its rows.
- Every night at 3:15, `DeleteAbandonedUploadedImagesJob` runs `UploadedImage::DeleteAbandoned`. It first destroys references to records that no longer exist (deleted with `delete_all`, say), then destroys each image that has no references and an `unreferenced_at` over 24 hours ago (the `abandoned` scope). Destroying an image deletes its stored file and its references.

A record saved before references existed has none, so the nightly job would delete its images a day later. `bin/rails uploaded_images:update_references` records the references of every record in every model that includes `UsesUploadedImages`.

## Importing from Discourse

`bin/rails "forum:import_discourse[<database url>,<uploads directory>,<reputation scores>]"` imports the old Discourse forum (`Forum::DiscourseImport::Run`). It reads a copy of Discourse's Postgres database, restored from a backup or a snapshot, over a read-only connection. The uploads directory is a copy of Discourse's uploads folder, the one that holds `default`. The reputation scores are a JSON Lines file, described under "Reputation" below. Nothing calls the live forum.

The import runs before the forum opens, and its code will be deleted after the real run. Once anyone has written a thread or a post here, it refuses to run (`ForumInUseError`), because it would write over what happened here. The check looks at threads and posts only, and a run would also write over edits and likes made here to imported posts, so run it only before the forum opens. `bin/rails "messages:import_discourse[<database url>,<uploads directory>]"` imports the private messages the same way (see "Private messages" below).

- **Ids.** Each thread keeps its topic's id and slug, and each post keeps its post number, so `/t/<slug>/<id>/<number>` on Discourse matches `/forum/t/<slug>/<id>/<number>`. `discourse_id` on threads, posts and uploaded images records where each came from. After each batch the import moves the threads' id sequence past the highest id, so new threads never take an imported topic's id.
- **Running again.** Until the forum opens, the import can run again, for example on a newer copy of the database. Each thread stores the time of the latest change to its topic, its posts, their likes or their polls' votes (`discourse_updated_at`). A run skips the threads that are up to date, so a run that stops part way picks up where it stopped, and a later run imports only what changed. A changed topic is imported again in one transaction: its posts are found by `discourse_id` and rewritten, and its edit history and likes are replaced. At the end of a run, it deletes each imported thread whose topic it didn't import this time, because Discourse deleted it, unlisted it, made it a private message or moved it to a category that stays out. A thread whose topic failed stays. Pass `force` as the fourth argument to import every topic again, for example after changing a setting.
- **Settings.** `Forum::DiscourseImport` (`app/models/forum/discourse_import.rb`) holds every choice: where each Discourse category goes, private messages, unlisted topics, the moderation status of imported posts and which category watches carry over. If a Discourse category has no place there, or the settings or the topic map name a category key we don't have, the import stops before it starts. It also stops if a Discourse category that only some people could read (`read_restricted`, on the category or its parent) would go into a category that a signed-out visitor can see. Moving a category's topics somewhere private, or leaving them out, is a change to `CATEGORIES`.
- **The topic map.** Every public Discourse topic was sorted by hand into one of our categories, with its track and exercise, by reading its title and opening post. `db/data/forum_discourse_topic_map.jsonl` holds the result, one line per topic: `{"id":123,"category":"support_content","track":"ruby","exercise":"two-fer"}`. `Forum::DiscourseImport::TopicMap` reads it.
- **Categories, tracks and exercises.** `MapCategory` places each topic. A topic in the topic map takes its category, track and exercise from the map.
  The track and exercise are kept in every category.
  If no track or exercise has the map's slug at import time, the thread has none, and the report lists the slug under `topic_map_slugs_not_found`. Every other topic goes by its Discourse category (`CATEGORIES`). Every bootcamp category goes into Bootcamp, which only bootcamp members and moderators see. Every translation category (`i18n`, `i18n/<locale>` and `exercism/i18n`) goes into Translation.
  A topic in one of them that nobody replied to, counting only the posts the import keeps, is left out and counted under `left_out`, because these are Discourse's pinned per-language posts such as "[German Review] Glossary".
  A topic in a language's category, whose slug is `i18n-` and the lowercased locale (`i18n-pt-br`), gets that locale (`pt-BR`), whether it is in the topic map or not.
  A topic in a language that the site doesn't serve, or in `i18n` itself, has no locale. `staff` and `oss-management` stay out. Each other category goes where most of its topics went in the map. A topic in `programming/<slug>` goes to Programming with that track. A tag that is a track's slug sets the track if the category didn't, and a tag that is one of the track's exercises sets the exercise. Other tags are dropped. The rules for `staff`, `oss-management` and Bootcamp apply to topics in the map too, so a topic moved into one of those categories after the map was made stays private. Category description topics ("About the X category") are left out.
- **Users.** Discourse signed people in with Exercism, and the website sent the Exercism user's id as the external id, so each Discourse user's single sign-on record names their Exercism user. Discourse's system user becomes ours (user 1). Everyone else becomes the ghost user: Discourse's bot, users deleted on Discourse, and Exercism accounts that no longer exist. Likes by the ghost user are dropped.
- **Posts.** Normal posts are imported, and small actions ("closed this topic"), moderator notices and whispers are left out. Deleted content isn't imported, as deleting here removes it. A topic that Discourse deleted, or unlisted (`LEAVE_OUT_UNLISTED`), is left out before its category is looked up, so a deleted topic in a category Discourse has since deleted is left out too. A later run removes a thread imported from it before. A reply that Discourse deleted, hid after flags, or that its author deleted, is left out. A deleted opening post of a topic that is still there keeps its place with no content, likes or edit history, as when its author deletes it here. A thread's `last_post_number` is the highest number Discourse gave out in the topic, so the numbers of posts left out are never given out here. Every thread comes across unpinned, whatever Discourse pinned, and a run again unpins a thread that an earlier run imported as pinned. A closed or archived topic is locked from the time of its "closed" small action. `ConvertMarkdown` rewrites Discourse's own syntax: `[quote]` becomes "@handle wrote:" and a blockquote (taking the handle from `username:` when Discourse wrote a full name first), `[details]` becomes `<details>`, `[poll]` becomes a list of its options with their final results, marked as a closed poll from the old forum (`ConvertPoll`), with only its options if only staff could see its results, image sizes in alt text go, and common emoji shortcodes become emoji, unless they are inside other text, as in `Foo::x::Bar`. Discourse's track emoji (`:track_python:`) become our track shortcodes (`:lang-python:`). Each `@username` becomes the handle its Exercism user has today, so a mention of someone who has since changed their handle doesn't lead to whoever has the old one now. A mention of someone with no Exercism account stays as written. Display math written as `$$...$$` becomes `[math]...[/math]` if each `$$` is on a line of its own, or if it sits within one line with no space just inside the dollars (`$$x^2$$`), so `echo $$ and kill $$` stays as it is. Single `$` is left alone. Fenced, indented and inline code is never changed. Edits become revisions, and the plugin's accepted answer becomes the resolution, wherever the plugin's version kept it. If Discourse's `edit_history_visible_to_public` setting was off, no edit history comes across, because only staff could see it. Staff could also hide one revision. Its text is also the "before" side of the next revision, so neither of the two comes across. Each thread's People column and last poster are worked out as it is imported (`Forum::Thread::UpdatePosters`). The polls in old revisions and drafts keep only their options.
  Discourse's announcement of the move to the new forum (`LEFT_OUT_TOPIC_IDS`) is left out.
- **Reading positions, watches and mutes.** After the topics, `ImportTopicUsers` reads Discourse's `topic_users` in batches of 5,000 and writes each batch with one statement for readings and one for watches.
  `last_read_post_number` becomes the reading in `forum_thread_readings`, so the Unread and New lists carry on from Discourse.
  Discourse numbers its small actions too, so a reading past the thread's last imported post is cut back to that post, and the next post written here shows as unread.
  A reading only moves forwards, as in `Forum::Thread::UpdateReading`, and it doesn't add to `views_count`, which comes from the topic's views.
  A notification level of watching (3) becomes a watch, and muted (0) becomes a mute.
  Tracking (2) and regular (1) get no row, because neither tells someone about every new post.
  So a topic someone only tracked on Discourse isn't in their Unread list here, because Unread holds only the threads they watch.
  A watch or mute changes on a later run only if Discourse's `notifications_changed_at` is newer than ours.
  Rows for topics that weren't imported, and for the ghost and system users, are left out.
- **Category watches.** `ImportCategoryUsers` reads `category_users`.
  A category watch here tells someone about each new thread in the category, so both watching (3) and watching first post (4) become a row in `forum_category_watches` for the category the topics went to.
  Watches on the track categories, and on the categories in `CATEGORY_WATCHES_LEFT_OUT`, stay out, because their topics go into a much broader category here.
  Our forum has no category mutes, so muted (0) is counted in the report.
  A watch someone stopped here comes back if the import runs again.
- **Reputation.** The old topics were scored for forum help reputation outside the website, and the import is given the result as a file with one line per topic: `{"topic_id":123,"points":{"<discourse username>":5}}` (other keys are ignored). The file isn't in the repo. Copy it to the machine that runs the import and pass its path. `ReputationScores` reads it before anything is imported, and a point value other than 1, 3 or 5 stops the import. After the topics, `ImportReputation` gives each person in a topic's `points` a `ForumHelpToken` for the imported thread, at level `positive` (1), `significant` (3) or `solved` (5), earned on the day of the thread's last post. Each username is found in Discourse's `users` table and mapped to an Exercism user as above. A person who isn't found, or who becomes the ghost or system user, gets no token and is counted under `reputation_people_not_found`. Someone who already has a token for the thread keeps it, so the step can run again. Every imported thread has `reputation_awarded` set, scored or not, so `AwardForumReputationJob` never scores it.
  The tokens and the Contributor badge are given the normal way, so someone who earns the badge gets its "added to the contributors page" notification and email.
- **Tags.** Our forum has no tags, and nobody can watch a track or an exercise across every category, so `CountTagUsers` counts the tag watches and mutes in `tag_users` by what each tag would become (a track, an exercise or nothing) for the report.
- **Drafts.** `ImportDrafts` reads `drafts`. A new topic draft becomes the user's new thread draft, with its title, category, track and exercise, and the newest one wins because our forum keeps one. If its category wasn't imported, it keeps its text and has no category. A reply draft becomes the draft for its thread, if the topic was imported. Drafts of edits and private messages stay out. The text is converted as posts are. A draft changes only if Discourse's is newer than ours, so a draft someone carried on writing here is kept, and one they published or deleted here comes back if the import runs again.
- **Notifications.** `ImportNotifications` runs last, after the watches and mutes, and brings across the notifications people had waiting on Discourse, so they find them here as unread.
  It reads only unread rows of `notifications` about a post in a topic that was imported, and skips any whose post wasn't imported.
  Mentioned and quoted become `ForumMentionNotification`, replied and posted become `ForumPostNotification`, and watching first post becomes `ForumThreadNotification` (see `NOTIFICATION_TYPES`).
  Discourse also sends "posted" about an opening post to the people who watch its category, so that becomes a new thread notification too.
  Likes, badges, private messages and every other type stay out.
  Our rules about who hears about a post apply (`Forum::Post::RetrieveNotifiableUsers`): nobody hears about a post they can't see, their own post or a thread they muted, and each person hears about a post once.
  An unread notification about a thread holds back further new-post notifications about it, as in `Forum::Post::NotifyThreadWatchers`.
  A notification about a post held for moderation stays pending with the post.
  Each notification keeps Discourse's time, and its email is marked as skipped, so no `User::Notification::Activate` or `User::SendEmail` job is queued and nobody gets an email.
  A notification already brought across, or one read here since, isn't made again on a later run.
  The import stops before it starts if the copy of the database has no `notifications` table (`MissingNotificationsError`).
- **Private messages.** `Conversation::DiscourseImport::Run` imports the user-to-user private messages that weren't deleted as conversations, with the messages in date order, and the same conversion as posts. The topics between the same people become one conversation, and their titles are dropped. A message sent to a group goes to everyone in the group now, as Discourse let the group's members read it, and the report counts these under `topics_sent_to_groups`. Topics with Discourse's tutorial bot, with someone who has no Exercism account, or with only one person (such as two Discourse accounts of the same Exercism user) are left out. Imported messages count as read and send no emails. It refuses to run once anyone has written a message here (`MessagesInUseError`), because the old messages would count as read and sort after the new ones.
- **No forum or message emails.** Running either import (the forum or the messages) sends no forum notification, no private message notification and no email about either, during the run or when the jobs it queued run afterwards.
  The import writes threads, posts, likes, watches, readings, drafts and messages straight to the tables, and never through the commands that notify people (such as `Forum::Post::Create` or `Conversation::Message::Create`).
  The one exception is reputation: tokens and the Contributor badge are awarded as normal, so a badge notification and its email can result.
  The only other jobs it queues are Active Storage's analysis of each copied image and, when it removes a thread, `Forum::Thread::ForgetReputationLinks`, and neither of them tells anyone anything.
  A test in each import's `run_test.rb` runs the import over the fixtures, runs every job it queued, and checks that the only notifications and emails are badge ones.
  Anything people do on the forum after the import notifies them as normal.
- **Uploads.** The old forum only took images, up to 4MB. Each image (`upload://<base62 sha1>` or `/uploads/default/...`) is copied once through `UploadedImage::Create`, and the post points at the copy. Each imported post and draft records the images it shows, as any other does (`UsesUploadedImages`), so the nightly cleanup keeps them. An upload that isn't an image (see `IMAGE_TYPES`), a missing file or one the checks refuse becomes its name as text, and the report counts each reason under `uploads_left_out`. The report also counts every upload in Discourse's `uploads` table that isn't an image, by extension, under `non_image_uploads`, so that any file of another type would be noticed.

## Development data

`bin/rails forum:seed_dev` replaces the forum's development data with sample threads in the fixed categories. They are about tracks and exercises that `db:seed` makes, so every filter shows something, and some are watched or muted by iHiD.

After the sample threads it adds a thread for each check in `FORUM_CHECKS.md` (`lib/forum_check_seed.rb`), with users whose handles start `check-` and say what they are for. The person working through the checks stays signed in as themselves. `TESTER=<handle>` names them (iHiD by default), and both seeds give them the threads, replies, readings and conversations the checks call theirs (`DevSeed.tester!`). Before each check, `bin/forum-check-state <handle> <state>` sets their roles and moderation state straight in Postgres, so it takes under a second. `bin/rails messages:seed_dev` adds a conversation for each of its messages checks (`lib/messages_dev_seed.rb`). These threads and conversations have fixed ids from 900001, so the list can link to them. Both seeds drop the jobs their commands queue (`DevSeed.without_background_jobs` in `lib/dev_seed.rb`), so Jev doesn't change the moderation states they set up and nobody gets emails, and the forum seed works out each thread's counts and People column itself.

### Search syntax

The search box, the search page's `q` and the JSON search's `q` all take words and filters in one string. `Forum::Thread::ParseSearchQuery` turns the string into a `Forum::SearchQuery` (the words, and the filters as typed). `Forum::Thread::Search` looks up the users, categories and tracks and runs it. Filter names and values ignore case. A value can be in quotes (`user:"alice"`), and a list is separated by commas (`track:ruby,go` means either). A filter that isn't known, or has a value that can't be read (`status:later`, `min_posts:many`), stays in the words. So does `@word` unless it is a user's handle, and `#word` unless it is a category, so `#include` and `@Override` can be searched for. The long forms (`user:alice`, `category:ruby`) are always filters. Different filters all have to match.

| Filter                                                            | Finds                                                                                                                                                                                                                                                                             |
| ----------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `@alice`, `user:alice`, `@me`                                     | Threads with a post by that user                                                                                                                                                                                                                                                  |
| `started:@alice`                                                  | Threads that the user started                                                                                                                                                                                                                                                     |
| `#ruby`, `#parent:sub`, `category:parent/sub`                     | A category. A parent category includes its subcategories. A category the user can't see finds nothing                                                                                                                                                                             |
| `track:ruby`, `track:general`                                     | A track, or threads about no track                                                                                                                                                                                                                                                |
| `exercise:two-fer`                                                | An exercise                                                                                                                                                                                                                                                                       |
| `locale:pt-BR`                                                    | Translation threads about that language. The case doesn't matter, and a locale that isn't in `Forum::THREAD_LOCALES` stays in the words                                                                                                                                           |
| `status:open`, `locked`, `resolved`, `unresolved`, `noreplies`    | Thread status (`noreplies` is a thread with only its opening post, and the old `solved`, `unsolved` and `answered` still work)                                                                                                                                                    |
| `in:pinned`                                                       | Pinned threads                                                                                                                                                                                                                                                                    |
| `in:title`, `in:first`, `in:replies`                              | Only titles, only opening posts (and titles), or only replies                                                                                                                                                                                                                     |
| `with:images`                                                     | Posts with a markdown image or an `<img>`                                                                                                                                                                                                                                         |
| `min_posts:`, `max_posts:`, `min_views:`, `max_views:`            | Thread counts                                                                                                                                                                                                                                                                     |
| `after:`, `before:`                                               | A year, a month, a day (`2026`, `2026-12`, `2026-12-05`) or a number of days ago (`7`). `after` starts at the beginning of the period and `before` stops at the beginning of it, as in Discourse, so `after:2026` includes all of 2026 and `before:2026` ends on 31 December 2025 |
| `in:likes`, `in:posted`, `in:started`, `in:watching`, `in:unseen` | Threads with a post you liked or wrote, threads you started or watch, or with posts you haven't read. They need a signed-in user and find nothing for anyone else                                                                                                                 |
| `order:latest`, `oldest`, `likes`, `views`, `relevance`           | The order of the results. Relevance is the default, and is the latest activity when there are no words                                                                                                                                                                            |

Filters about posts (a user, `in:replies`, `with:images`, `in:likes`, `in:posted`) mean the search looks at posts and not titles: a thread matches if one post meets all of them and has the words. With no words, filters alone list the threads that meet them, and each result shows the best matching post (the latest one, when there are no words). `in:title` looks at titles only. A search with no words and no filters finds nothing.

### Quick search and the search page

The forum's bar (`QuickSearch`) and the search modal (`SearchModal`) have the same search box (`search/SearchBox.tsx`), which shows its filters as bubbles before the text. In a category's list and on a thread page the bar's box starts with "This category" (`useSearchScope`), and removing that bubble searches all threads. A filter typed in the box, such as `@iHiD`, becomes a bubble at the next space (`takeFilters`), and typing another category replaces "This category". Backspace at the start of the text removes the last bubble. The bar lists no results. Enter or the search button shows them in a modal. There is no search inside one thread. The icon at the end of the box opens a popover with the advanced search's fields (`search/FilterFields.tsx`), which add and remove bubbles. In the modal, the icon opens the same fields in a drawer above the results. Half a second after any change to its text or fields, it searches again. The modal and the search page show 15 results a page (`Inertia::Forum::Search`). The modal's page controls replace its results and leave the URL alone.

If the last word starts a filter (`#`, `@` or `track:`), the box waits a quarter of a second and calls `GET /api/v2/forum/search/quick?q=` with that word. The response has `suggestions` for it (`Forum::Thread::SuggestSearchFilters`), and picking one makes it a bubble in place of that word. The endpoint also gives up to five `threads` for other text, which the box doesn't use. Signed-out visitors can use it, and Rack::Attack limits it to 90 calls a minute for each IP address. `GET /api/v2/forum/tracks/:slug/exercises` is also public, for the advanced panel's exercise dropdown, and Rack::Attack limits it to 60 calls a minute for each IP address.

The search page has the same bar (`QuickSearch` with `initialQuery` and `onSearch`), which starts with the page's search and shows its results on the page in place of the modal, and "Search tips" (`SearchHelp`) under it lists the filters. The bar's filter fields are the advanced search (`AdvancedSearch`): category, track, exercise, posted by, status, sort order, dates, minimum posts, and the signed-in person's own threads. They read the filters out of the text and write them back with `utils/forum/search-query.ts`, so the URL only ever has `q`. The date fields mean what the text means: the "Posted before" field set to 2026-03-15 writes `before:2026-03-15`, which stops at the start of 15 March. A date such as `after:7` stays in the text and leaves the date field empty. If the filters can't load because the page is older than the server, the browser goes to the search page with `#filters`, which opens them there.
