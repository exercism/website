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

## Emails for watched threads and categories

## Bootcamp category

- Run `bin/rails runner 'Forum::Category::CreateDefaults.()'`, then open `/forum` (`pages/Forum/Threads/Index.tsx`) as three users: one with `bootcamp_attendee` or `bootcamp_mentor` set on their user data, a moderator, and a normal user. The first two should see a Bootcamp card in the category cards (`components/forum/threads/ThreadFilters.tsx`), and the normal user and a signed-out visitor shouldn't. As a bootcamp member, start a thread in Bootcamp from the New thread modal (`components/forum/composer/ComposerModal.tsx`), check that it isn't in All threads but is in the Bootcamp list and in Unread, New and "Your threads", and that the normal user gets a 404 at its URL (`pages/Forum/Threads/Show.tsx`) and at `/forum/c/bootcamp`, and finds nothing when searching for its title at `/forum/search` (`pages/Forum/Search/Index.tsx`) or in the quick search box (`components/forum/layout/QuickSearch.tsx`).
