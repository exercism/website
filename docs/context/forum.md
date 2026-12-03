# The forum

Exercism's forum is at `/forum`. Rails controllers serve its pages as Inertia pages, as described in "Inertia pages" in `AGENTS.md`. Each action calls `render_inertia` with a React component and the page's data as props. Inertia is only for these GET page visits. Every write goes from React to the JSON API (see "Writes"). The forum is in English only, so its routes are in `config/routes/website_en.rb`.

Props reach React with camelCase keys (`viewerState`, `threadStates`), so the forum's types in `components/forum/types.ts` use camelCase. This page names props the way React reads them, except where it says otherwise.

## Where things are

| What                          | Where                                                                      |
| ----------------------------- | -------------------------------------------------------------------------- |
| Page controllers              | `app/controllers/forum/`                                                   |
| JSON endpoints                | `app/controllers/api/forum/`, under `/api/v2/forum`                        |
| Commands, models, serializers | `app/commands/forum/`, `app/models/forum/`, `app/serializers/forum/`       |
| Pages                         | `app/javascript/pages/Forum/`                                              |
| Components and their types    | `app/javascript/components/forum/`, with CSS modules beside the components |
| Hooks and helpers             | `app/javascript/hooks/forum/`, `app/javascript/utils/forum/`               |

## Pages

| URL                                                      | Action                             | Component               |
| -------------------------------------------------------- | ---------------------------------- | ----------------------- |
| `/forum` (`?order=top`, `?filter=unread\|new`, `?page=`) | `Forum::HomeController#index`      | `Forum/Home/Index`      |
| `/forum/c/<slug>` and `/forum/c/<parent>/<slug>`         | `Forum::CategoriesController#show` | `Forum/Categories/Show` |
| `/forum/tag/<tag>`                                       | `Forum::TagsController#show`       | `Forum/Tags/Show`       |
| `/forum/search?q=`                                       | `Forum::SearchController#index`    | `Forum/Search/Index`    |
| `/forum/t/<slug>/<id>` and `/<post number>`              | `Forum::ThreadsController#show`    | `Forum/Threads/Show`    |
| `/forum/new` (`?category=<id>`)                          | `Forum::ThreadsController#new`     | `Forum/Threads/New`     |
| `/forum/t/<slug>/<id>/reply` (`?to=<post number>`)       | `Forum::PostsController#new`       | `Forum/Posts/New`       |

Every page that a signed-out visitor can reach (everything but the two composer pages) renders on the server for every visitor, with `inertia_ssr!` in its controller. The composer pages need sign-in, so they render in the browser. A thread URL with the wrong slug redirects permanently to the right one. A URL with a post number shows the page that holds that post and scrolls to it.

## Writes

Creating threads, replying, editing, deleting and marking resolutions all go to the JSON API, as the rest of the website does. The pages don't reload afterwards. Each endpoint returns the resources it created or changed, and the page updates itself from them.

| Write             | Endpoint                                                 | Response                                                                                                           |
| ----------------- | -------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------ |
| New thread        | `POST /api/v2/forum/threads`                             | `{ thread }`, and the client visits the thread                                                                     |
| Delete thread     | `DELETE /api/v2/forum/threads/:id`                       | `{ thread }`, and the client visits `thread.category`                                                              |
| Reply             | `POST /api/v2/forum/threads/:id/posts`                   | `{ post, thread, viewerState }`                                                                                    |
| Edit post         | `PATCH /api/v2/forum/posts/:id`                          | `{ post }`                                                                                                         |
| Delete post       | `DELETE /api/v2/forum/posts/:id`                         | `{ post, thread }`, with `post` as the placeholder, or `{ thread }` for the opening post, which deletes the thread |
| Mark resolution   | `PATCH /api/v2/forum/threads/:id/resolution` (`post_id`) | `{ thread, posts }`                                                                                                |
| Unmark resolution | `DELETE /api/v2/forum/threads/:id/resolution`            | `{ thread, posts }`                                                                                                |

Posts are serialized for the signed-in user, so a deleted post is the same placeholder that the thread page shows. `posts` in a resolution response are the posts whose `isResolution` changed. `viewerState` in a reply has the new post in `editablePostIds` and `deletablePostIds`. Each write keeps the permission, onboarding, staff-only, closed-thread and deleted-content checks of the page it came from.

Failures use the API's normal error JSON. A validation failure is a 400 with `error.errors`, a list of messages for each field. A refused action has an error `type` such as `forum_thread_closed` and its `message`. A rate limit is a bare 429. `ForumRequestError` in `utils/forum/api.ts` carries the message to show.

Each user's writes are limited with `rate_limit_for_user` in the API controllers. `config/initializers/rack_attack.rb` raises the per-IP limit of the delete and resolution endpoints to 10 a minute. The other writes use its default of 5.

### Updating the thread page

`hooks/forum/thread-page-updates.ts` makes every change to the thread page's props after a write. A component calls the API and then one named update, and never changes props itself. Each update is made in one step with `router.replace`, using the props the page has at that moment. If the browser has moved to another page by then, it changes nothing.

- `postAdded` adds the reply to the page, replaces the thread (counts, last poster), adds the post to the writer's `editablePostIds` and `deletablePostIds`, and sets `postNumber` so the page scrolls to it. It changes the URL to the post's URL in the history entry Inertia manages, without a request, so Back and Forward still work. It clears the page's `replyDraft`, because the server deletes the draft. If the reader isn't on the thread's last page, or that page is full (`posts.meta.perPage`), it visits the post's URL instead.
- `postChanged` replaces the edited post.
- `postDeleted` replaces the post with its placeholder, replaces the thread (counts, last poster, resolution), and takes the post out of `editablePostIds` and `deletablePostIds`.
- `resolutionChanged` replaces the thread and the posts whose flag changed.
- `threadDeleted` visits the thread's category.

The thread's `lastReadPostNumber` is not on the page. The server marks the writer's new reply as read.

## Who can see and do what

- Anyone can read the forum, and so can users who haven't onboarded. `Forum::BaseController` skips both checks, and a controller that needs a user calls `authenticate_user!` and `ensure_onboarded!`. Both are the application's own, so a sign-in redirect, a 404 or a rate limit is an ordinary response. If an Inertia visit gets one, the browser loads the visited URL as a normal page (`inertia/page-load-fallback.ts`).
- `Forum.moderator?` decides who counts as a forum moderator: a user with the website's `moderator` role (admins count too). Moderators can see deleted content and staff-only categories (the category column is still called `staff_only`). They can edit and delete anyone's posts and threads, reply and edit in closed threads, and mark any thread's resolution. Staff-only categories and threads are a 404 for everyone else.
- A moderator's edit of someone else's post makes a revision that records the moderator as the editor, so the edit history shows who made each edit. `viewerState` has `editablePostIds` (every post, for a moderator), `deletablePostIds`, `canMarkResolution` and `canReply`.
- `viewer` is shared with every page: the signed-in user, or null. Read it with `useViewer()`. A page's other per-user props (`threadStates`, `viewerState`) are empty or null for a signed-out visitor.
- A link that opens a composer only does so for a user who can post. Anyone else follows the link, and the page sends them to sign in or to onboarding. A signed-out visitor who presses Like goes to `/users/sign_in?auth_return_to=` and comes back.

## Deleting posts and threads

Deleting works as it does on Discourse. Deleting sets `deleted_at`, which is never cleared, and keeps the row. Use the `not_deleted` scope, `Forum::Thread#visible_to?` and `Forum::Post#content_visible_to?`. There is no `default_scope`.

- **Replies.** Authors can delete their own replies at any time, in closed threads too. Moderators can delete anyone's reply. A deleted reply stays in its place for everyone, as "This post was deleted by its author". For everyone but moderators, the author included, the server sends no content, author, likes or actions for it, and its edit history is a 404. Moderators see what it said, marked as deleted. Nobody can edit, like, reply to or mark as the resolution a deleted post, but replies to it still link to its placeholder.
- **Threads.** Authors can delete their own thread while nobody else has replied: it has no posts by other users that aren't deleted. Moderators can delete any thread. Deleting the opening post deletes the thread, so the same rule applies, and the Delete action is hidden when it isn't allowed. A deleted thread is a 404 for everyone but moderators, its author included, and the author goes to its category after deleting it. Moderators see it with a notice, and nobody can reply in it. It is in no list, search or count, for anyone.
- **Counts.** `posts_count` and unread markers count only the posts that aren't deleted, so a placeholder never makes a thread look unread. Post numbers are never reused, so new posts take the number after `Forum::Thread#last_post_number`, which includes deleted posts, and unread counts compare post numbers with the reading.
- `Forum::Post::Delete` takes the post off the thread's `posts_count` and `likes_count`, moves `last_posted_at` and `last_post_user` back to the latest post left, and unmarks it if it was the resolution. `Forum::Thread::Delete` takes the thread off its category's and tags' `threads_count`.
- Cloudflare can keep serving a signed-out visitor's copy of a thread for up to ten minutes after something in it is deleted (see Caching).

## Head tags

Every page renders `<PageHead meta={meta} />`. Its controller builds `meta` with `forum_meta` in `Forum::BaseController`, which calls `page_meta` with the page's title (followed by " | Exercism") and description. The canonical URL is the page's path without its query string, so `?page=` and `?order=` don't make duplicates. A thread's canonical URL leaves out the post number. Search has no canonical URL, because its URLs hold whatever a visitor typed.

## Caching

Signed-out page loads of the home, category, tag and thread pages are cached by Cloudflare for ten minutes. Nothing purges them. Search isn't cached, because its URLs hold whatever a visitor typed. An Inertia request gets JSON from the same URL as the page, and Cloudflare can't tell the two apart, so `InertiaConcern` makes every Inertia response `private, no-store`.

Because the HTML is cached, `ThreadViewBeacon` tells the server when someone views a thread. The server counts only signed-out visitors there. A signed-in visitor's view is counted when `ReadingTracker` saves how far they have read.

## Props and the API

A partial reload (`router.reload({ only })`) names props as the controller gives them, in snake_case (`new_thread`, `reply_draft`, `thread_states`). The server picks the props first and camelCases their keys after. `utils/forum/partial-reloads.ts` holds the lists that pages reuse.

`utils/forum/api.ts` sends snake_case bodies and returns camelCase results. Rails spells "HTML" in uppercase when it camelCases (`contentHTML`), because the `HTML` acronym is set in `config/initializers/inflections.rb`. `humps`, which `sendRequest` uses, writes `contentHtml`, so `request` in `api.ts` converts the keys again. A post has the same keys whether it came from a page or from the API.

## JSON endpoints

Besides the writes, other things aren't a page visit, so they have endpoints under `/api/v2/forum`: likes, saving and deleting drafts, uploads, the markdown preview, mention autocomplete, revisions, the reading position and the view beacon. `app/javascript/utils/forum/api.ts` has one function for each.

These endpoints need a signed-in user, apart from two. Anyone who can read a post can read its edit history (`GET /api/v2/forum/posts/:id/revisions`), signed out included, as on Discourse. The view beacon counts signed-out visitors. Both return a 404 for staff-only threads to everyone but moderators, and for deleted posts and threads to everyone but moderators. Like every forum endpoint, they are never cached.

A post with earlier versions shows "Edited" and when, from its `edited_at`, with the exact time on hover. Clicking it opens `PostRevisionsModal`, which steps through the edits with the two versions side by side, or one above the other on a phone.

## The layout

Every forum page and component must work at phone, tablet and desktop widths. Check new UI at each width before it ships: nothing may overflow the screen, and side-by-side layouts stack on a phone.

Every page sets `layout = forumLayout`. Inertia keeps `ForumLayout` mounted between pages. It holds the forum bar, the reply dock, the new-thread modal and the toasts.

## Footnotes

`Forum::Post::ScrubHTML` drops every `id`, except on footnote elements: the `fn-*` id on a note's `<li>` and the `fnref-*` id on a reference's `<a>`. Those ids, and the `#fn-*` and `#fnref-*` links to them, get the prefix `user-content-`, so a post can't take an id that the page uses itself.

## Images from other sites

A post can take an image from another site (`![](https://elsewhere/x.png)` or an `<img src>`). Until we have a copy, the post shows that image as a link, so the reader's browser never calls the other site (`Forum::Post::LinkRemoteImages`, run by `RenderMarkdown`). After a post is created or edited, `Forum::Post::CopyRemoteImages` runs in a Sidekiq job on the `background` queue. It downloads each image (up to 10 a post) with `Forum::Upload::FetchRemoteImage`, saves it with `Forum::Upload::Create` (so SVGs become PNGs and the usual size and type limits apply), and rewrites the post's markdown and HTML to the upload's URL. The rewrite makes no revision and leaves `edited_at` alone. If an image can't be copied, the markdown keeps the original address and the post keeps showing a link.

`FetchRemoteImage` guards against server-side request forgery. It allows only http and https on ports 80 and 443. It resolves the host and refuses any address that isn't public (private, loopback, link-local such as the cloud metadata address, shared, multicast and reserved ranges, and IPv4 addresses written inside IPv6). It connects to the address it checked, and applies the same checks to each of at most 3 redirects. It has timeouts, a size cap while the body streams in, and a content type check.

## The composer

`components/forum/composer/Composer.tsx` writes new threads, replies and edits. Its `target` says which.

- **Replies** open in `ReplyDock`, docked to the bottom of the screen, when someone clicks Reply. It stays open across forum pages, and its height is kept in `localStorage`. `hooks/forum/use-reply-dock.ts` holds which thread and post it replies to, and loads the draft with a partial reload of the thread page's optional `replyDraft` prop. After a reply, the page adds the post itself (see "Updating the thread page") and scrolls to it.
- **New threads** open in a full-screen modal over the current page, without changing the URL. `hooks/forum/use-new-thread-modal.ts` loads the categories, tags and draft with a partial reload of the optional `newThread` prop, which every forum page has.
- **Edits** open in a full-screen modal from the post's Edit button, and have no draft.
- **As a page**, at `/forum/new` and the reply URL, for a direct visit or a link opened in a new tab.

`useDraft` saves what is typed a second after typing stops, and sends any unsaved change when the page closes. Publishing deletes the draft on the server.

`MarkdownEditor` is a textarea with a toolbar, image uploads and @mention autocomplete. Its text operations are pure functions in `utils/forum/markdown-editing.ts`. `MarkdownPreview` asks the server for the preview, so it matches the saved post.

Uploads can be PNG, JPEG, GIF, WebP or SVG. An SVG can hold script, so `Forum::Upload::Create` turns every SVG into a PNG and stores only the PNG. It treats a file as an SVG if its type or name says so, or if its content starts with `<`. `Forum::Upload::ConvertSVG` does the conversion by running `rsvg-convert` as a child process, because Active Storage blocks libvips' SVG loader in the Rails process. It passes the SVG on stdin, so librsvg loads only `data:` URLs and ignores every other image or file reference. If the SVG is malformed, or rsvg-convert takes over 10 seconds or makes a PNG over 5MB, the upload fails, and the composer shows the reason. Production installs `rsvg-convert` from `librsvg2-bin`, and on macOS it comes from `brew install librsvg`.

The toolbar's Details button wraps the selection in a collapsible `<details>` block. Its Date button inserts a `<time datetime>` in UTC, with readable UTC text inside (`utils/forum/local-time.ts`). `Forum::Post::ScrubHTML` keeps the `datetime` if it is a valid ISO 8601 date or date-time. The server renders the UTC text, and `MarkdownContent` rewrites it in the reader's locale and time zone in an effect, after hydration.

## Development data

`bin/rails forum:seed_dev` replaces the forum's development data with sample threads.
