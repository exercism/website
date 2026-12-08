# Things to check

The forum's PRs are merged into this branch. Each one adds what needs checking by hand under its own heading below, with the UI components involved.

## Mobile

- Every forum page and component at phone, tablet and desktop widths: the thread list, the thread page and its "Thread at a glance" box, the composer (as a modal and as its own page), the search panel, quick search, the track and exercise dropdowns, and the moderator dropdowns.

## Spoilers

## Large pastes

## Spellcheck

## The r/forum redirect

- Visit `/r/forum` and check that it redirects to `/forum` on the same site (the forum's thread list, `app/javascript/pages/Forum/Threads/Index.tsx`), not to the old Discourse forum.
- Click the forum links that use this redirect and check they land on `/forum`: the community page button (`app/views/community/show.html.haml`), the nav submenu (`app/helpers/view_components/nav_helpers/nav_submenus.rb`), the Discord settings page link (`app/views/settings/integrations.html.haml`) and the editor's Get Help panel (`app/javascript/components/editor/GetHelp/GetHelpPanelComponents/GetHelpPanelCommunityHelp.tsx`).

## Discourse import

## Flagging

## Category watching

- Signed in, open a category's list (such as `/forum/c/programming`) and turn on "Watch this category" at the bottom of its card on the left (`threads/CategoryWatchToggle.tsx`, `common/WatchSwitch.tsx`, `threads/ThreadFilters.tsx`). Reload the page and check that it is still on, then turn it off.
- Watch Bugs and problems, then pick an area such as Account from its dropdown. The card should say "You're watching every area of Bugs and problems." Stop watching Bugs and problems, and check that the area now has its own "Watch this area" switch.
- Signed out, click the switch on a category's list and check that it takes you to sign in.
- On a phone, open "Categories and filters" and check that the switch fits the card. On All threads there should be no switch.
- The thread page's "Watch this thread" switch should look and work as before (`thread/WatchToggle.tsx`).

## Emails for watched threads and categories

## Bootcamp category

- Run `bin/rails runner 'Forum::Category::CreateDefaults.()'`, then open `/forum` (`pages/Forum/Threads/Index.tsx`) as three users: one with `bootcamp_attendee` or `bootcamp_mentor` set on their user data, a moderator, and a normal user. The first two should see a Bootcamp card in the category cards (`components/forum/threads/ThreadFilters.tsx`), and the normal user and a signed-out visitor shouldn't. As a bootcamp member, start a thread in Bootcamp from the New thread modal (`components/forum/composer/ComposerModal.tsx`), check that it isn't in All threads but is in the Bootcamp list and in Unread, New and "Your threads", and that the normal user gets a 404 at its URL (`pages/Forum/Threads/Show.tsx`) and at `/forum/c/bootcamp`, and finds nothing when searching for its title at `/forum/search` (`pages/Forum/Search/Index.tsx`) or in the quick search box (`components/forum/layout/QuickSearch.tsx`).

## Server rendering after the rebase onto main

- Load a reply page directly, such as `/forum/t/<slug>/<id>/reply?to=2` (`pages/Forum/Posts/New.tsx`). A spinner should show for a moment, then the composer (`components/forum/composer/Composer.tsx`) with the draft and the "replying to" line. The browser console should have no hydration warnings. Do the same for `/forum/new?track=ruby` (`pages/Forum/Threads/New.tsx`), which should open the thread list with the new-thread modal over it.
- Check the head tags (title, description and canonical URL) on `/forum`, a category, a thread with a post number in its URL, and a search (`app/inertia/forum/`). A search should have no canonical URL.

## Category URLs

- Click through the category cards, the area dropdown and the track dropdown on `/forum` (`components/forum/threads/ThreadFilters.tsx`). The address bar should show `/forum/programming`, `/forum/programming/ruby`, `/forum/bugs-and-problems/translation`, `/forum/bugs-and-problems/translation/ruby` and `/forum/bugs-and-problems/ruby`, with Latest, Top, Unread, New and the "Filter" dropdown (`threads/ThreadListTabs.tsx`, `threads/MineFilter.tsx`) adding only `?order=`, `?filter=`, `?mine=` and `?status=`.
- Open `/forum/programming/general` and `/forum/programming/<track>/<exercise>` for an exercise with threads (`pages/Forum/Threads/Index.tsx`). The heading should name the track and exercise, and the list should only have their threads. Start a new thread from there and check that the composer has the track and exercise filled in (`layout/ForumActions.tsx`).
- Open a thread about an exercise (`pages/Forum/Threads/Show.tsx`). The breadcrumbs (`layout/use-forum-crumbs.ts`) should end with the track and then the exercise, and each should open its list. The track link in "Thread at a glance" (`thread/ThreadGlance.tsx`) should open the track's list.
- Old URLs should redirect: `/forum/c/programming?track=ruby&order=top` to `/forum/programming/ruby?order=top`, and `/forum/c/bugs-and-problems/translation` to `/forum/bugs-and-problems/translation`.
- View the page source of a track's list and an exercise's list, and check that the title, description and canonical URL name the track and exercise. View the source of a thread page, and check that it has a `<script type="application/ld+json">` with a `BreadcrumbList` (`inertia/PageHead.tsx`).
- Delete a thread of your own as its author, and check that you land on its category's new URL (`hooks/forum/thread-page-updates.ts`).

## Bootcamp in All threads

- Open `/forum` (`pages/Forum/Threads/Index.tsx`) as a bootcamp member (`bootcamp_attendee` or `bootcamp_mentor` on their user data), as a moderator and as a normal user, with a thread in Bootcamp and one in a staff-only category. The bootcamp member should see the Bootcamp thread in All threads, with Bootcamp as its category label (`components/forum/threads/ThreadRow.tsx`), and the All threads count on its card should include it (`components/forum/threads/ThreadFilters.tsx`). The moderator should see both threads there, and the normal user and a signed-out visitor neither.

## Categories in code

- Run the migration on your development database, then `bin/rails forum:seed_dev`. It should finish without errors, and `/forum` (`pages/Forum/Threads/Index.tsx`) should show the same category cards as before, with each thread still in its category and the counts on the cards (`components/forum/threads/ThreadFilters.tsx`) unchanged.
- Choose "Bugs, problems and questions" on `/forum`. Its card should have the new description, and the address bar should show `/forum/support`. Its area dropdown should list Questions first, then Translation, Accessibility, Content, Account and Other. Translation's description should read "Translating Exercism, and problems with translations." in the composer's category dropdown (`components/forum/composer/CategorySelect.tsx`) and on `/forum/support/translation`.
- Start a thread in Questions from the New thread modal, and check that it shows at `/forum/support/questions` and under "Bugs, problems and questions" in All threads, with that category's colour and icon (`components/forum/categories/category-tone.ts`).
- Open old links: `/forum/bugs-and-problems`, `/forum/bugs-and-problems/translation/ruby?order=top` and `/forum/c/bugs-and-problems/account`. Each should redirect to the same list under `/forum/support`, keeping `?order=top`.
- Start a thread in an area from the New thread modal (`components/forum/composer/ComposerModal.tsx`), close the modal before posting, reopen it, and check that the draft kept its category. Post it, then as a moderator move it to another category with the Category dropdown in "Thread at a glance" (`components/forum/thread/ThreadKeysEditor.tsx`).
- Turn "Watch this category" and "Watch this area" on and off on a list (`components/forum/threads/CategoryWatchToggle.tsx`), and reload to check that the switch keeps its state.
- As a maintainer admin (the `maintainer_admin` role) who isn't a moderator, choose Building Exercism on `/forum`. The area dropdown should offer Maintainer admins and not Moderators. Start a thread in Maintainer admins, and check that it shows in All threads and in the counts, and that `/forum/building-exercism/maintainer-admins` lists it.
- As a plain maintainer (the `maintainer` role only), check that Building Exercism offers neither area, that `/forum/building-exercism/maintainer-admins` and `/forum/building-exercism/moderators` are 404s, that the maintainer admins' thread is a 404 at its URL (`pages/Forum/Threads/Show.tsx`), and that searching for its title at `/forum/search` (`pages/Forum/Search/Index.tsx`) and in the quick search box (`components/forum/layout/QuickSearch.tsx`) finds nothing.
- As a moderator who isn't a maintainer admin, check that Building Exercism offers Moderators and not Maintainer admins, that the maintainer admins' thread is a 404 and missing from All threads and search, and that Bootcamp still shows. Start a thread in Moderators and check the plain maintainer and the maintainer admin can't see it.
- As an admin, check that Building Exercism offers both areas, and that All threads lists the threads from both.
