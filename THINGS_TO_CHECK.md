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

- Signed in, open a category's list (such as `/forum/c/using-exercism`) and turn on "Watch this category" at the bottom of its card on the left (`threads/CategoryWatchToggle.tsx`, `common/WatchSwitch.tsx`, `threads/ThreadFilters.tsx`). Reload the page and check that it is still on, then turn it off.
- Watch Building Exercism, then pick an area such as Website from its dropdown. The card should say "You're watching every area of Building Exercism." Stop watching Building Exercism, and check that the area now has its own "Watch this area" switch.
- Signed out, click the switch on a category's list and check that it takes you to sign in.
- On a phone, open "Categories and filters" and check that the switch fits the card. On All threads there should be no switch.
- The thread page's "Watch this thread" switch should look and work as before (`thread/WatchToggle.tsx`).

## Emails for watched threads and categories
