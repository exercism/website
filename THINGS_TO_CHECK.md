# Things to check

The forum's PRs are merged into this branch. Each one adds what needs checking by hand under its own heading below, with the UI components involved.

## Mobile

- Every forum page and component at phone, tablet and desktop widths: the thread list, the thread page and its "Thread at a glance" box, the composer (as a modal and as its own page), the search panel, quick search, the track and exercise dropdowns, and the moderator dropdowns.

## Spoilers

- In the composer (`components/forum/composer/CodeMirrorEditor.tsx`, `EditorToolbar.tsx`), select a few words and click the Spoiler button (the crossed-out eye). The words get `[spoiler]...[/spoiler]` around them, the button shows as pressed while the cursor is inside, and clicking it again gives back the original text. Select several lines, including a code block, and check the markers go on lines of their own.
- Check the preview (`composer/MarkdownPreview.tsx`) shows the spoiler blurred, and that clicking it there reveals it.
- In a published post (`components/forum/post/MarkdownContent.tsx`), check an inline spoiler and a block spoiler around a code block are blurred, can't be selected or copied, and reveal on click. Check a link inside a spoiler isn't followed by the first click, and that Tab reaches a spoiler and Enter or Space reveals it. Check both light and dark themes.
- Check a `<details>` block still shows its "Spoiler" summary, and that a blurred spoiler inside one reveals on click once the block is open.
- Send a private message with an inline and a block spoiler (`components/conversations/MessageItem.tsx`), and check they blur and reveal as in a post.
- Search for a word near a spoiler (`components/forum/search`) and check the excerpt leaves the spoiler out. Mark a reply containing a spoiler as the answer and check the answer box (`post/AnswerBox.tsx`) leaves it out too.
- Preview the new-message email (`/rails/mailers/notifications_mailer/conversation_message`) and the forum emails (`forum_post`, `forum_mention` and `forum_thread`) for a message and a post with an inline spoiler, a block spoiler and a `<details>` block. Check each one shows "(spoiler hidden, view it on Exercism)" in place of every spoiler, in both the HTML and the plain-text parts, and that the rest of the message still reads well in the plain-text part, with each link's address after its text.

## Large pastes

- In the composer (`components/forum/composer/CodeMirrorEditor.tsx`), paste 10 or more lines of code from an editor. Check the modal (`composer/LargePasteModal.tsx`) appears, and that each of its three buttons does what it says: "Paste as it is", "Code block" and "Code block in a spoiler". Check that straight quotes (`"` and `'`) stay straight, and that indentation and blank lines survive.
- Check that pasting fewer than 10 lines, or pasting inside an existing code block, goes straight in with no modal, and that Escape or clicking outside the modal pastes nothing.
- Try it in the reply dock, the new-thread modal and the edit modal, and at phone width. The three buttons are on one line on a desktop, and on a line each on a phone.

## Spellcheck

- Open a new thread or reply (`app/javascript/components/forum/composer/CodeMirrorEditor.tsx`) in Chrome, Safari and Firefox. Type a misspelled word such as "teh wrold" and check that the browser underlines it and offers corrections on right-click.
- Type a misspelled word inside `inline code` and inside a fenced code block. Check that it has no underline. Words in normal text around it should still be underlined.
- Add a code block to an existing draft, then edit above it. Check that the underlines stay off in the code as the text moves.

## The r/forum redirect

- With "Open the forum" on at `/admin/site_settings`, visit `/r/forum` and check that it redirects to `/forum` on the same site (the forum's thread list, `app/javascript/pages/Forum/Threads/Index.tsx`), not to the old Discourse forum.
- Click the forum links that use this redirect and check they land on `/forum`: the community page button (`app/views/community/show.html.haml`), the nav submenu (`app/helpers/view_components/nav_helpers/nav_submenus.rb`), the Discord settings page link (`app/views/settings/integrations.html.haml`) and the editor's Get Help panel (`app/javascript/components/editor/GetHelp/GetHelpPanelComponents/GetHelpPanelCommunityHelp.tsx`).

## Discourse import

- After a trial import, open `/forum` (`pages/Forum/Threads/Index.tsx`) and check that the imported threads are listed in the categories, tracks and exercises given by the topic map (`db/data/forum_discourse_topic_map.jsonl`), with the right counts in the category cards. Check a few under `/forum/support/exercises-and-content` and `/forum/programming/ruby`. The run's report lists any track or exercise slug in the map that no longer exists, under `topic_map_slugs_not_found`.
- Open some old threads at `/forum/t/<slug>/<id>`, using the same slug and id as on forum.exercism.org (`pages/Forum/Threads/Show.tsx`), including a long one with `/<post number>` on the end. Compare each with the original: the posts and their order, the authors, quotes (`utils/forum/post-quotes.ts`), `[details]` blocks, code blocks, emoji, images, the likes on each post (`components/forum/post/LikeButton.tsx`), the green resolution and its box (`components/forum/thread/AnswerBox.tsx`), the "Edited" history (`components/forum/post/PostRevisionsModal.tsx`), and the numbers in "Thread at a glance" (`components/forum/thread/ThreadGlance.tsx`).
- Check that threads by people who have deleted their Exercism account show the ghost user, that a closed Discourse topic is closed here, and that deleted posts show as placeholders.
- Search for a few phrases from old threads at `/forum/search` (`pages/Forum/Search/Index.tsx`) and with the quick search box (`components/forum/layout/QuickSearch.tsx`).
- Sign in as someone who used the Discourse forum and open the Unread and New tabs at `/forum?filter=unread` and `/forum?filter=new` (`components/forum/threads/ThreadListTabs.tsx`). Unread should list the threads you watched on Discourse with posts after where you stopped reading there (tracked topics aren't imported, so they aren't in Unread), and New should leave out the recent threads you read there. Check that a thread you watched on Discourse is in "Your threads" > Watching (`components/forum/threads/MineFilter.tsx`) with the switch on (`components/forum/thread/WatchToggle.tsx`), and that a thread you muted has it off.
- As a moderator, check that unlisted and deleted Discourse topics show with the deleted notice, and that nothing from the staff or oss-management categories was imported. Check that every topic from Discourse's bootcamp categories is in the Bootcamp category (`/forum/bootcamp`), and that a user without `bootcamp_attendee` or `bootcamp_mentor` gets a 404 there. Check that the topics from the `i18n` categories are in Translation (`/forum/support/translation`).
- Open https://forum.exercism.org/t/3024 and its imported thread side by side, and check that the poll in the first post (`pages/Forum/Threads/Show.tsx`) shows as a list of its options with their final votes and percentages, under "Poll from the old forum (closed)".
- Open imported posts with images and check that each image shows (`pages/Forum/Threads/Show.tsx`). Check that `non_image_uploads` in the run's report is empty. If it isn't, Discourse holds uploads of other types, which came across as their names only.
- Sign in as someone who had unfinished drafts on Discourse. Open New thread (`components/forum/composer/ComposerModal.tsx`) and check it starts with their newest new topic draft, with its category, track and exercise. Open a thread they had started replying to and click Reply (`components/forum/composer/ReplyDock.tsx`), and check the reply holds their draft.
- Sign in as someone who watched categories on Discourse, open those categories at `/forum/<slug>`, and check that the eye button after the title (`components/forum/threads/CategoryWatchToggle.tsx`) is on.
- Find an imported post that had `$$...$$` math on Discourse (about 13 old posts) and check that the formula renders as display math (`pages/Forum/Threads/Show.tsx`). Check that a post with a lone `$$` in text or code is unchanged.
- After a trial import, run `UploadedImage.where.not(discourse_id: nil).where.missing(:references).count` in a console and check that it is 0, so the nightly cleanup (`app/commands/uploaded_image/delete_abandoned.rb`) won't delete any imported image. Then open an imported post that had an image and check that it still shows the day after.

## Flagging

- As a user who can report (maturing or trusted, such as an Insider or someone with the staff role), open a thread with someone else's posts. Each of their posts has a flag button, and your own posts don't (`components/forum/post/PostActions.tsx`). Press it: a modal asks what's wrong, and "Something else" needs more info before Flag post works (`components/forum/post/FlagModal.tsx`). Send it, and the post is replaced by "This post is being checked by a moderator" (`components/forum/post/HiddenPostPlaceholder.tsx`). Reload the page, and it is still replaced, for you, for other users, for a moderator and signed out.
- As a signed-in user who can't report (a new account with no reputation, forum posts or mentoring), open the same thread. No post has a flag button. Signed out, the button shows and takes you to sign in.
- Flag the last reply in a thread, then check the thread list: the last poster is now the reply before it (`components/forum/threads/ThreadRow.tsx`). Flag a thread's opening post, and the list shows the thread with no author. Search for words in a flagged post, and it doesn't come up (`/forum/search`).
- As a moderator, open `/moderation/review/posts` after flagging. The forum post is listed as "Forum post", with the thread's title, the post's text, the reason, who flagged it, and a link that opens the post in its thread (`pages/Moderation/ReviewPosts/Index.tsx`). Approve it, and it shows again in the thread, with a red flag for the user who flagged it (`components/forum/post/FlagButton.tsx`). Flag another and reject it, and it shows as deleted.

## Category watching

- Signed in, open a category's list (such as `/forum/programming`) and click the eye button after the title (`threads/CategoryWatchToggle.tsx`, `common/WatchButton.tsx`). A toast says "Watching “Programming”", and the button's tooltip then says "Unwatch “Programming”". Reload the page and check that it is still on, then turn it off. A toast says "No longer watching “Programming”".
- Watch Bugs and problems, then pick an area such as Account from its dropdown. The button should be on and locked, with the tooltip "You're watching all of “Bugs, problems and questions”". Stop watching Bugs and problems, and check that the area's button now works.
- Signed out, click the button on a category's list and check that it takes you to sign in.
- On a phone, check that the button fits after a long title. On All threads there should be no button.
- The thread page has an eye button on the right of its title (`thread/ThreadWatchToggle.tsx`). Clicking it shows a toast that says "Watching thread" or "No longer watching".

## Emails for watched threads and categories

- Preview the three emails: run `bin/rails forum:seed_dev`, then open http://local.exercism.io:3020/rails/mailers/notifications_mailer/forum_thread, `/forum_post` and `/forum_mention` (the HTML and text parts). Each shows a recent post as if it went to iHiD (`app/views/mailers/notifications_mailer/_forum_email.html.haml`, `_forum_email.text.haml`, `NotificationsMailer#forum_thread`, `#forum_post` and `#forum_mention`). Check that titles are in “curly quotes” and that a title ending in "?" isn't followed by a colon.
- With Sidekiq running, sign in as one user and watch a thread, then reply to it as another user. The first user should see "... posted in “...”" in the notifications dropdown, and get the email about 10 minutes later in the development mail viewer. Reply again before reading the thread, and check that no second notification or email comes. Open the thread, reply again as the other user, and check that a new one comes.
- Watch a category (such as Off-topic), and start a thread in it as another user. The dropdown and the email's subject should say "... started a new thread titled “<title>” in Off-topic". Reply to that thread as a third user, and check that the category's watcher gets nothing about the reply. Start another thread that mentions the category's watcher, and check that they get both the new-thread notification and the mention.
- Watch a category, and start a thread in it as a user whose posts wait for Jev (an untrusted user). The watcher should see nothing in the dropdown and get no email until the opening post is approved on the Review posts page (`pages/Moderation/ReviewPosts/Index.tsx`). Do the same as a user in purgatory, and check that the notification comes once the user is approved.
- Mention a user (`@handle`) in a reply to a thread they don't watch. They should see "... mentioned you in “...”" and get an email with View thread and no Unwatch button. Mention someone who watches the thread and has an unread notification about it, and check that the mention still comes. Mute a thread as a user, mention them in it, and check that nothing comes.
- Edit a post to add a second mention. Only the newly mentioned person should hear about it. Edit it again, and check that nobody hears twice.
- Mention a user who also watches the thread. They should get only the mention, not "posted in" as well.
- In a new-post email, click View thread and check that it opens the post and marks the notification read. Click Unwatch while signed out. It should open the thread at `/forum/t/<slug>/<id>?unwatch=...` (`pages/Forum/Threads/Show.tsx`), with a modal over it asking "Stop emails about this thread?" (`components/forum/thread/UnwatchModal.tsx`), and opening it should change nothing. Press Keep watching, and check that the modal closes, `?unwatch=` leaves the address bar, and a reload doesn't open it again. Open the link again and press Unwatch. A toast should say you won't get more emails about the thread, and you should stay on the thread. Signed in as that user, the thread's eye button (`components/forum/thread/ThreadWatchToggle.tsx`) should turn off straight away.
- In a new-thread email, click Unwatch. The modal should ask "Stop emails about new threads in “<category>”?". Press Unwatch, and check that the toast names the category and that the category's eye button (`components/forum/threads/CategoryWatchToggle.tsx`) is off.
- Change a character in the token, and open a token from one thread on another thread's URL. Each should show a toast saying the link has expired or isn't valid, with no modal.
- On the communication preferences page (`/settings/communication_preferences`), check that the Forum section has three options (new threads in the parts of the forum I watch, new posts in threads I watch, mentions), and that turning each one off stops only its own emails (`components/settings/CommunicationPreferencesForm.tsx`).
- Check that you get nothing about your own posts, and that someone without the moderator role gets nothing about a thread in the Moderators area of Building Exercism, even if they watch Building Exercism or are mentioned in it.
- Reply to a watched thread as a user whose posts wait for Jev (an untrusted user). The watcher should see nothing in the dropdown and get no email until the reply is approved on the Review posts page (`pages/Moderation/ReviewPosts/Index.tsx`). Reject a held reply instead, and check that nothing ever comes.
- Reply to a watched thread, then delete the reply within ten minutes. After a reload, the watcher's dropdown should no longer have the notification, and no email should come. Do the same, but disable the reply's author in place of deleting it, and check that no email comes.
- Set a user's language to German, and send them a forum email. The email and its Unwatch link should be in German, and the link should open `/de/forum/t/<slug>/<id>?unwatch=...` with the modal in German (`components/forum/thread/UnwatchModal.tsx`). The forum's new strings show as their keys until the translation process has run on this PR.

## Bootcamp category

- Run `bin/rails runner 'Forum::Category::CreateDefaults.()'`, then open `/forum` (`pages/Forum/Threads/Index.tsx`) as three users: one with `bootcamp_attendee` or `bootcamp_mentor` set on their user data, a moderator, and a normal user. The first two should see a Bootcamp card in the category cards (`components/forum/threads/ThreadFilters.tsx`), and the normal user and a signed-out visitor shouldn't. As a bootcamp member, start a thread in Bootcamp from the New thread modal (`components/forum/composer/ComposerModal.tsx`), check that it isn't in All threads but is in the Bootcamp list and in Unread, New and "Your threads", and that the normal user gets a 404 at its URL (`pages/Forum/Threads/Show.tsx`) and at `/forum/c/bootcamp`, and finds nothing when searching for its title at `/forum/search` (`pages/Forum/Search/Index.tsx`) or in the quick search box (`components/forum/layout/QuickSearch.tsx`).

## Server rendering after the rebase onto main

- Load a reply page directly, such as `/forum/t/<slug>/<id>/reply?to=2` (`pages/Forum/Posts/New.tsx`). A spinner should show for a moment, then the composer (`components/forum/composer/Composer.tsx`) with the draft and the "replying to" line. The browser console should have no hydration warnings. Do the same for `/forum/new?track=ruby` (`pages/Forum/Threads/New.tsx`), which should open the thread list with the new-thread modal over it.
- Check the head tags (title, description and canonical URL) on `/forum`, a category, a thread with a post number in its URL, and a search (`app/inertia/forum/`). A search should have no canonical URL.

## Category URLs

- Click through the category cards, the area dropdown and the track dropdown on `/forum` (`components/forum/threads/ThreadFilters.tsx`). The address bar should show `/forum/programming`, `/forum/programming/ruby`, `/forum/support/translation`, `/forum/support/translation/pt-BR` and `/forum/support/exercises-and-content/ruby`, with Latest, Top, Unread, New and the "Filter" dropdown (`threads/ThreadListTabs.tsx`, `threads/MineFilter.tsx`) adding only `?order=`, `?filter=`, `?mine=` and `?status=`.
- Open `/forum/programming/general` and `/forum/programming/<track>/<exercise>` for an exercise with threads (`pages/Forum/Threads/Index.tsx`). The heading should name the track and exercise, and the list should only have their threads. Start a new thread from there and check that the composer has the track and exercise filled in (`layout/ForumActions.tsx`).
- Open a thread about an exercise (`pages/Forum/Threads/Show.tsx`). The breadcrumbs (`layout/use-forum-crumbs.ts`) should end with the track and then the exercise, and each should open its list. The track link in "Thread at a glance" (`thread/ThreadGlance.tsx`) should open the track's list.
- Old URLs should redirect: `/forum/c/programming?track=ruby&order=top` to `/forum/programming/ruby?order=top`, and `/forum/c/bugs-and-problems/translation` to `/forum/bugs-and-problems/translation`.
- View the page source of a track's list and an exercise's list, and check that the title, description and canonical URL name the track and exercise. View the source of a thread page, and check that it has a `<script type="application/ld+json">` with a `BreadcrumbList` (`inertia/PageHead.tsx`).
- Delete a thread of your own as its author, and check that you land on its category's new URL (`hooks/forum/thread-page-updates.ts`).

## Bootcamp in All threads

- Open `/forum` (`pages/Forum/Threads/Index.tsx`) as a bootcamp member (`bootcamp_attendee` or `bootcamp_mentor` on their user data), as a moderator and as a normal user, with a thread in Bootcamp and one in a staff-only category. The bootcamp member should see the Bootcamp thread in All threads, with Bootcamp as its category label (`components/forum/threads/ThreadRow.tsx`), and the All threads count on its card should include it (`components/forum/threads/ThreadFilters.tsx`). The moderator should see both threads there, and the normal user and a signed-out visitor neither.

## Categories in code

- Run the migration on your development database, then `bin/rails forum:seed_dev`. It should finish without errors, and `/forum` (`pages/Forum/Threads/Index.tsx`) should show the same category cards as before, with each thread still in its category and the counts on the cards (`components/forum/threads/ThreadFilters.tsx`) unchanged.
- Choose "Bugs, problems and questions" on `/forum`. Its card should have the new description, and the address bar should show `/forum/support`. Its area dropdown should list Questions first, then Translation, Accessibility, Exercises & Content, Account and Other. Translation's description should read "Translating Exercism, and problems with translations." in the composer's category dropdown (`components/forum/composer/CategorySelect.tsx`) and on `/forum/support/translation`.
- Start a thread in Questions from the New thread modal, and check that it shows at `/forum/support/questions` and under "Bugs, problems and questions" in All threads, with that category's colour and icon (`components/forum/categories/category-tone.ts`).
- Open old links: `/forum/bugs-and-problems`, `/forum/bugs-and-problems/content/ruby?order=top` and `/forum/c/bugs-and-problems/account`. Each should redirect to the same list under `/forum/support` (Content's under `/forum/support/exercises-and-content`), keeping `?order=top`.
- Start a thread in an area from the New thread modal (`components/forum/composer/ComposerModal.tsx`), close the modal before posting, reopen it, and check that the draft kept its category. Post it, then as a moderator move it to another category with the Category dropdown in "Thread at a glance" (`components/forum/thread/ThreadKeysEditor.tsx`).
- Turn the eye button on and off on a category's list and an area's list (`components/forum/threads/CategoryWatchToggle.tsx`), and reload to check that the button keeps its state.
- As a maintainer admin (the `maintainer_admin` role) who isn't a moderator, choose Building Exercism on `/forum`. The area dropdown should offer Maintainer admins and not Moderators. Start a thread in Maintainer admins, and check that it shows in All threads and in the counts, and that `/forum/building-exercism/maintainer-admins` lists it.
- As a plain maintainer (the `maintainer` role only), check that Building Exercism offers neither area, that `/forum/building-exercism/maintainer-admins` and `/forum/building-exercism/moderators` are 404s, that the maintainer admins' thread is a 404 at its URL (`pages/Forum/Threads/Show.tsx`), and that searching for its title at `/forum/search` (`pages/Forum/Search/Index.tsx`) and in the quick search box (`components/forum/layout/QuickSearch.tsx`) finds nothing.
- As a moderator who isn't a maintainer admin, check that Building Exercism offers Moderators and not Maintainer admins, that the maintainer admins' thread is a 404 and missing from All threads and search, and that Bootcamp still shows. Start a thread in Moderators and check the plain maintainer and the maintainer admin can't see it.
- As an admin, check that Building Exercism offers both areas, and that All threads lists the threads from both.

## Code review

- This review moved and renamed components without changing what they do. The headings above still use the old paths: `threads/ThreadFilters.tsx` is now `threads/CategoryCards.tsx` (with `threads/CategoryCard.tsx`), `threads/MineFilter.tsx` is `threads/ThreadFilterMenu.tsx`, `layout/QuickSearch.tsx` is `search/QuickSearch.tsx`, `search/SearchFiltersModal.tsx` is `search/SearchModal.tsx`, `layout/use-forum-crumbs.ts` is `hooks/forum/use-forum-crumbs.ts`, `thread/WatchToggle.tsx` is `thread/ThreadWatchToggle.tsx`, `thread/ThreadKeysEditor.tsx` is `thread/ModeratorControls.tsx`, and `thread/AnswerBox.tsx` is `post/AnswerBox.tsx`.
- Look over every forum page at phone and desktop widths for anything that moved: the thread list and its category cards (`threads/CategoryCards.tsx`), the Filter menu (`threads/ThreadFilterMenu.tsx`), a thread page with its sidebar boxes (`thread/ThreadGlance.tsx`, `thread/ThreadNumbers.tsx`, `thread/ExerciseLink.tsx`, `thread/ModeratorControls.tsx` as a moderator), a deleted post and a post's edit history (`post/PostRevisionsModal.tsx`), the search bar, its filters popover and the search modal (`search/QuickSearch.tsx`, `search/SearchModal.tsx`), and the search page with Advanced search open (`search/AdvancedSearch.tsx`). The CSS rules moved between modules with their values unchanged, so nothing should look different, apart from the loading spinner in the filters popover and drawer, which has its 16px top padding back.
- In a reply, open the Date button's picker (`composer/DatePicker.tsx`) and press Insert, then again with Enter in the date field. The date should go into the text and the reply should stay unposted.
- Edit a post, change its text, and press Edit on the same post again (`hooks/forum/use-reply-dock.ts`). Nothing should happen, and Cancel should still ask before it discards the change.
- Open `/forum/programming/<track>/<exercise>`, then choose another track from the card's dropdown and another category (`pages/Forum/Threads/Index.tsx`). The heading, the tab links, the browser's title and Start new thread should follow each choice and drop the old exercise.
- In the composer (`composer/Composer.tsx`): open `/forum/new?track=<slug>&exercise=<slug>` after typing and deleting a draft, and check that the track and exercise are filled in. Switch between the Markdown and Preview tabs and the split layout (`composer/EditorBox.tsx`), drag the divider and the dock's top edge, make the window shorter with the dock open, and type `@` and a few letters to check the mention menu (`composer/MentionMenu.tsx`).
- On the search page, type `alice, bob` into Posted by (`search/AdvancedSearch.tsx`) and check that the commas and spaces stay as typed. In the Filter menu, tick two choices quickly and check that both stay ticked.
- As a moderator, open a deleted thread and check that its posts show the like count with no Like or Flag button (`post/PostActions.tsx`), and that selecting text in a deleted post shows no quote toolbar (`thread/QuoteSelection.tsx`).
- Open `/forum/t/<slug>/<id>/999` for a short thread and check that it shows the thread's last page.

## Moderation

- This PR changes some of what "Flagging" above describes. A flagged post now shows as "This is a post being checked", it stays the thread's last post, its author and moderators still see it, and a report on a trusted author's post leaves it visible. Check those lines against the steps below.
- Jev checks posts in a Sidekiq job, so run `bin/dev` with Sidekiq, and use three accounts: an untrusted one (a new account with no reputation, forum posts or mentoring), a maturing one (an Insider) and a moderator.
- As the untrusted author, start a thread and reply in another (`components/forum/composer/Composer.tsx`). Straight after posting, each post shows with "This post is being checked by our moderation systems" (`components/forum/post/PostModerationNote.tsx`), with no Like, Reply or Flag button and no quote toolbar (`components/forum/post/PostActions.tsx`, `components/forum/thread/QuoteSelection.tsx`). Your new thread is in your own lists. Once Jev passes them, the note goes on a reload.
- As a reader (another signed-in account, and signed out), open the same threads while the untrusted author's posts wait for Jev. The new thread is a 404 and is missing from All threads, its category's count and `/forum/search` (`pages/Forum/Threads/Index.tsx`, `pages/Forum/Search/Index.tsx`). The reply is missing from its thread, though the thread's reply count and last poster already include it (`components/forum/threads/ThreadRow.tsx`).
- As the maturing author, reply in a thread. The reader sees the reply at once. Edit it and it stays visible while Jev checks it again.
- As a trusted user, flag the maturing author's reply (`components/forum/post/FlagModal.tsx`). The reply becomes "This is a post being checked" for you, the reader and signed out (`components/forum/post/HiddenPostPlaceholder.tsx`). As the maturing author, you still see it, with the banner "This post is being checked by moderators", and you can't edit it. Flag a trusted user's post, and it stays as it was, with a red flag. The reader, signed-out visitors and its author also see it as normal.
- As a moderator, open the flagged reply's thread. You see the reply with the banner "This post needs checking" and the buttons Approve, Delete and Disable user (`components/forum/post/PostModerationNote.tsx`). Approve it, and the reader sees it again. Flag another reply and click Delete. Cancel the confirmation, and nothing changes. Click it again and confirm, and it shows as deleted. Flag the opening post of a thread, and the thread leaves the reader's lists and search, but its URL still opens with the opening post as "This is a post being checked".
- As a moderator, open the thread with the trusted user's reported post. It shows as normal, with the banner "This post needs checking" and the buttons Approve, Delete and Disable user (`components/forum/post/PostModerationNote.tsx`). Unlike a flagged post, you can still like it, reply to it, quote it and mark it as the resolution (`components/forum/post/PostActions.tsx`, `components/forum/thread/QuoteSelection.tsx`). Click Approve, and the banner goes. The item is gone from `/moderation/review/posts`. Report another of their posts, click Delete and confirm, and it shows as deleted.
- As a moderator, flag a reply by a throwaway account and click Disable user. Cancel the confirmation, and nothing changes. Click it again and confirm. The author is now disabled on `/moderation/users`, and the reader sees all of their posts as deleted. Enable them again on `/moderation/users`, and the flagged reply comes back with its buttons.
- Flag one of the untrusted author's older posts, so they go into purgatory. As the reader, their threads that someone else has replied to stay in lists with no author in the list row, and every post by them shown as "This is a post being checked" (`components/forum/post/HiddenPostPlaceholder.tsx`). Their other threads, older or new, are a 404 and out of lists. As the author, every post you open has the banner "This post is being checked by moderators", with no buttons. As a moderator, each post has the banner "This post needs checking" and the buttons Approve, Delete and Disable user (`components/forum/post/PostModerationNote.tsx`).
- As a moderator, click Delete on one of the purgatory author's replies. Cancel the confirmation, and nothing changes. Confirm, and the reply shows as deleted, and the author is still in purgatory on `/moderation/review/users`. Do the same on the opening post of one of their threads, and the thread is deleted. Then click Approve on another of their posts. Cancel, and nothing changes. Confirm, and the reader sees all of their posts again, and they are gone from `/moderation/review/users`.
- As a moderator on `/moderation/users`, disable the untrusted author. Their posts show as deleted to the reader, their threads are 404s, and the reply counts and last posters of threads they replied in go back (after the background job runs). Enable them again and it all comes back.

## Watching on reply

- Start a new thread (`components/forum/composer/Composer.tsx`). On the thread page, the eye button after the title is on (`components/forum/thread/ThreadWatchToggle.tsx`), the watching number beside the thread counts you (`components/forum/thread/ThreadNumbers.tsx`), and the thread is in the "I'm watching" filter (`components/forum/threads/ThreadFilterMenu.tsx`).
- Open someone else's thread that you don't watch, and reply. Without a reload, the eye button turns on and the watching number goes up by one.
- Mute a thread with the eye button, then reply in it. The eye button stays off and the watching number stays the same, and after a reload the thread is still muted.

## Math

- Post a reply with inline math in a sentence (`The area is [math]\pi r^2[/math].`) and a `[math]...[/math]` block in a paragraph of its own, such as a fraction or a matrix. The inline math should sit in the line of text, and the block should be centred on its own line (`components/forum/post/MarkdownContent.tsx`, `utils/forum/math.ts`). Check both in the light, sepia and dark themes.
- Post math with a mistake, such as `[math]\frac{a[/math]`, as a block and inline. Its TeX should stay visible, underlined, with KaTeX's message after it.
- Put `[math]x[/math]` in inline code and in a code block. It should show as written.
- Type math in the composer (`components/forum/composer/MarkdownPreview.tsx`). The preview should draw it as you type, without flashing the TeX on each keystroke.
- Open a thread with no math and check in the browser's network panel that no `katex` file or `KaTeX_` font loads. Then open one with math and check that they do.
- Search for a word from a post with math (`pages/Forum/Search/Index.tsx`). The excerpt should leave out a math block and show inline math as its TeX.
- Post a very wide equation as a block. On a phone, it should scroll sideways on its own and the page shouldn't.

## Forum follow-ups

- Signed in, open a category's list and open the Filter dropdown (`threads/ThreadFilterMenu.tsx`). Each choice shows a number after a moment. Tick "Started by me" and check that the list's length matches the number it showed, and that the status numbers now count only your threads. Signed out, the choices have no numbers.
- On a thread page, check the "watching" number in the numbers above the glance box (`thread/ThreadNumbers.tsx`). Click the eye button after the title (`thread/ThreadWatchToggle.tsx`): the number goes up by one, and down again when you mute it.
- As a moderator, mark a reply in someone else's thread as the resolution. The box under the opening post says "Resolved by <author>", "Jump to post" on the right and the resolution's first lines (`post/AnswerBox.tsx`). Edit the resolution and check that the box shows the new first lines. Put a spoiler (`details`) and a code block in the resolution, and check that neither shows in the box.
- In a thread with more than 20 posts, mark a post on the second page as the resolution, then open the first page. The box shows who resolved it and the first lines, and its arrow goes to the resolution.
- On the thread list at full width (1200px or more), check that the People column shows the starter first, the most frequent posters, and the last poster last, up to five avatars (`threads/ThreadRow.tsx`). Run `bin/rails forum:update_posters` first on existing development data, so older threads have their participants.
- In a console, make a test user who starts a thread, replies elsewhere, likes a post, marks a resolution, watches a thread and a category, leaves a draft and uploads an image, then run `User::DestroyAccount.(user)`. Check that their thread and posts show the ghost user on the thread page and in the list's People column, and that the like counts in the list and on the posts went down by one (`app/commands/forum/reset_user.rb`).
- After deleting that account, open a post that embedded the user's uploaded image, and check that the image still loads and that `Forum::Upload.last.user_id` is the ghost user's. Also upload an image that no post uses, and check that the upload and its blob are gone (`app/commands/forum/reset_user.rb`).
- Upload an image in the new-thread composer (`components/forum/composer/Composer.tsx`), wait for the draft to save, then in a console check `Forum::Draft.last.upload_references`. Post the thread and check that the reference has moved to the post (`Forum::Post.last.upload_references`) and the draft is gone.
- Upload an image in a reply, then discard the draft. In a console, check that `Forum::Upload.last.unreferenced_at` has just been set, then set it back by a day, run `Forum::Upload::DeleteAbandoned.()`, and check that the upload and its blob are gone (`app/commands/forum/upload/delete_abandoned.rb`).
- Post `![](https://<some public image>)`, wait for the copy, then edit the post and paste the same address again. Check that `Forum::Upload.where(origin: "<address>").count` stays at 1 (`app/commands/forum/post/copy_remote_images.rb`).
- Run `bin/rails forum:update_upload_references` on the development data, and check that the seeded post's image has a reference (`lib/tasks/forum.rake`).
- View a thread signed out, move the view's `created_at` back a day, run `DeleteExpiredForumAnonymousViewsJob.perform_now`, and check that viewing again adds to `views_count` (`app/jobs/delete_expired_forum_anonymous_views_job.rb`).
- On a track's thread list (such as `/forum/programming/ruby`), check that the heading and the track filter show Ruby with its icon at first paint, that the spinner in the filter turns into the arrow, and that the dropdown lists every active track (`components/forum/common/ForumTracks.tsx`, `threads/CategoryCards.tsx`). In the network tab there is one `GET /api/v2/forum/tracks`, and none on later forum visits in the same tab.
- Open a thread about an exercise and check that the exercise and track icons in the glance box are the real ones, including for an exercise with no icon of its own. Also check the track icons on the thread list and the search results (`thread/ExerciseLink.tsx`, `common/TrackLabel.tsx`).
- As a moderator, open the Track dropdown in the moderator controls on a thread page (`thread/ModeratorControls.tsx`). It shows the thread's track straight away, then the full list once it loads.
- Open the new-thread composer from `/forum/new?track=ruby&exercise=bob` and from `/forum/new?track=nope` (`composer/NewThreadFields.tsx`). The first keeps Ruby and Bob. The second clears the track once the list loads.
- Open the advanced search on the search page and in the search modal, and check that the track picker loads and filters (`search/AdvancedSearch.tsx`, `search/FilterFields.tsx`).
- Run `curl -sI <host>/api/v2/forum/tracks` and check for `Cache-Control: public, max-age=43200, s-maxage=600` (`app/controllers/api/forum/tracks_controller.rb`).

## Uploaded images

- Run `bin/rails db:migrate` on your development database, then open a forum post that had an image before this change and check that the image still loads (`db/migrate/20261209153949_generalise_forum_uploads_into_uploaded_images.rb` renames `forum_uploads` and keeps its files).
- Paste, drop and use the Image button to add a PNG and an SVG in a forum reply (`app/javascript/components/forum/composer/CodeMirrorEditor.tsx`). Each should upload, through `POST /api/v2/uploaded_images` in the browser's network tab, and show in the preview. A text file renamed to `.png` should show the reason it was refused.
- Upload an image in a reply, post it, then in a console check that `UploadedImage.last.references.map(&:referencer)` is the new post. Edit the image out of the post and check that the reference stays, because the revision still shows it.
- Upload an image in a reply and discard the draft. Check that `UploadedImage.last.unreferenced_at` has just been set, set it back by a day, run `UploadedImage::DeleteAbandoned.()`, and check that the image and its file are gone.
- Run `bin/rails uploaded_images:update_references` and check that it reports the forum's posts and drafts, and that the seeded post's image has a reference (`lib/tasks/uploaded_images.rake`).
- Delete a development account that has an image in a post, and check that the image still loads in that post and that `UploadedImage.where(user_id: User::GHOST_USER_ID)` includes it (`app/commands/uploaded_image/reset_user.rb`).

## Localisation

- Clone the translations first (`git clone --depth 1 --single-branch https://github.com/exercism/i18n.git /opt/exercism/efs/repos/i18n`), or every locale shows English. The forum's new strings won't be translated until the translation process has run on this PR, so until then the new text shows as its keys in other locales.
- Signed out, open `/de/forum`. The page heading, tabs, filter menu, category cards and empty states should be in German (`pages/Forum/Threads/Index.tsx`, `components/forum/threads/`). The category names and descriptions come from Rails (`config/locales/forum/categories.yml`). The posts and thread titles stay as written.
- Still on `/de/forum`, click a category, a thread, the search and "New thread". Every link should keep `/de` in the URL (`utils/forum/urls.ts`), and an old URL such as `/de/forum/bugs-and-problems` should redirect to `/de/forum/support`.
- On a thread in German (`pages/Forum/Threads/Show.tsx`), check the relative times, the reply and view counts, "Edited", the like button's label, the moderation banners on a flagged post (`components/forum/post/PostModerationNote.tsx`) and the confirmations when deleting a post. Dates written into posts should show in German (`components/forum/post/MarkdownContent.tsx`).
- Open the composer in German (`components/forum/composer/`): the toolbar's tooltips, placeholders, the draft indicator and the errors (post an empty reply, upload a file that isn't an image).
- Search in German (`components/forum/search/`): the quick search, the advanced search's labels and the search help.
- View the source of a German page. The canonical link should be the English URL, with no hreflang alternates. `/robots.txt` should disallow `/de/forum`.
- Sign in, set your language to German in settings, and open `/forum`. The forum should be in German on the unprefixed URL.
- Check a right-to-left locale (`/ar/forum`) at phone and desktop widths.
- English pages should look exactly as before, apart from large counts, which now show as "1.2K" where they showed "1.2k".
- As a moderator on a German thread, click "Move posts" in the moderator controls (`components/forum/thread/ModeratorControls.tsx`). The switches, the "Move this post" boxes on the posts (`components/forum/post/Post.tsx`), the bar at the bottom with its count (`components/forum/thread/MovePostsBar.tsx`) and the modal (`components/forum/thread/MovePostsModal.tsx`) should all be in German.
- Upload a file that isn't an image in the German composer. The reason it was refused should be in German (`config/locales/models/uploaded_image.yml`).
- Signed in with your language set to German, open `/messages` and a conversation (`pages/Conversations/`). The page should be in German.

## User credentials

- Open a thread with posts by people with several flairs, one flair and none. Beside each author's name, the chip (`components/user-identity/UserCredentials.tsx`, used in `components/forum/post/Post.tsx`) should match Idea 1 in the flair chip mock-up: the gold reputation icon and the short reputation, a thin divider, then one icon for each flair in order. Someone with no flairs should get just the reputation, with no divider. The post's avatar (`components/forum/post/PostAuthor.tsx`) should have no flair circle, and there should be no Staff tag.
- Hover over the reputation and each icon, then tab to them with the keyboard. Each should open the same card as on a profile page (`ReputationHoverCard` in `components/user-identity/UserReputation.tsx` and `FlairHoverCard` in `components/common/FlairChip.tsx`). On hover, the reputation's number should darken, with no outline, glow or background. When you tab to the reputation or an icon, a thin, soft purple ring should appear inside its rounded hover area, and the reputation's number should darken too. Clicking with the mouse should show no ring.
- Switch to the dark theme, then the system theme on a dark screen. The chip's border, background, divider and number should follow the theme, and on hover the number should brighten. The light, sepia and accessibility themes should look the same as the light one before this change.
- Open a thread in French and in German (`/fr/forum/...`, `/de/forum/...`). The reputation should read "9,8 k" in French and "9800" in German for someone with 9,800 reputation.
- Check a profile page's flair chips and reputation card still look and behave as before (`components/common/FlairChip.tsx`).

## Moving posts

- As a moderator, open a thread with a few replies, click Move posts in the moderators' box (`components/forum/thread/ModeratorControls.tsx`), choose two replies (`components/forum/post/Post.tsx`) and move them to a new thread in `MovePostsModal` (`components/forum/thread/MovePostsModal.tsx`). The browser should open the new thread, with the first chosen reply as its opening post and its author as the thread's author. Go back to the old thread: the remaining posts should keep their numbers, with gaps where the moved posts were, and its post count and last poster should be right.
- Move a reply that has likes and an edit history to an existing thread, found by searching in the modal. The browser should scroll to it at the end of that thread, and it should keep its likes and its edit history (`components/forum/post/PostEditedNote.tsx`).
- Mark a reply as the resolution, then move it. The old thread should show as unresolved.
- While choosing, a deleted reply and a flagged reply should have no "Move this post" checkbox, and the opening post should say it can't move.
- Check both threads in the thread list (`components/forum/threads/ThreadRow.tsx`): the counts and last poster should match what the threads show.
- On a German thread (`/de/forum/t/...`), move a reply to a new thread and then another to an existing thread. The browser should open each destination with `/de` still in the URL (`components/forum/thread/MovePostsModal.tsx`).

## Pinned threads and the moderators' switches

- Pin an old thread in a category. On that category's list (`pages/Forum/Threads/Index.tsx`, `components/forum/threads/ThreadRow.tsx`) it should be at the top, with its pin. On All threads it should sit where its last activity puts it, still with its pin.
- Pin an old thread in an area, such as Translation. It should be at the top of the area's list, and of its language's list, but in the parent's "All areas" list (Bugs, problems and questions) it should sit where its last activity puts it, still with its pin.
- As a moderator on a thread, press the Closed and Pinned switches in the moderators' box (`components/forum/thread/ModeratorControls.tsx`). Only the pressed switch should change. The category, track and exercise dropdowns should stay as they are, with no greying or flicker.

## Locked threads

- As a moderator, turn on the Locked switch in the moderators' box (`components/forum/thread/ModeratorControls.tsx`). The thread's glance box (`components/forum/thread/ThreadGlance.tsx`) and its row in the thread list (`components/forum/threads/ThreadRow.tsx`) should say Locked. Below the last post (`components/forum/thread/ThreadView.tsx`) there should be a bar saying the thread is locked and only moderators can reply, with "Reply to this thread" still under it. Reply on a post, quote some selected text, and publish: both should work.
- As a student, open the same thread. Below the last post there should be a bar saying "This thread is locked", with no "Reply to this thread", no Reply on any post (`components/forum/post/PostActions.tsx`), and no Quote in the toolbar that appears when you select text (`components/forum/thread/QuoteSelection.tsx`). Copy Quote and Share should still be there.
- As a student, open a thread's reply page (`/forum/t/<slug>/<id>/reply`) for a locked thread. It should send you back to the thread.
- As a student, open the reply dock on an open thread (`components/forum/composer/ReplyDock.tsx`), type something, and click through to the thread list. The dock stays open there. Have a moderator lock the thread in another browser, then click back into the thread from the list: the dock should close. Once the moderator unlocks the thread, Reply should open the dock with your draft. If you publish from the dock while it is still open after the lock, the composer should show "This thread is locked, so it can't take new replies."
- Search for `status:locked` in the forum search (`components/forum/search/AdvancedSearch.tsx`). It should find the locked thread.

## Messages counts and the New conversation modal

- Have someone send you three messages in one conversation and one in another. The Messages count in the profile menu (`app/helpers/view_components/user_menu.rb`) should say 2, one for each unread conversation, and hovering it should say "Unread conversations".
- Mute a conversation with unread messages (`components/conversations/MuteToggle.tsx`). Its row in the list (`components/conversations/ConversationList.tsx`) should lose its unread count and show the grey message count, and the menu count should drop by one. Unmute it, and the unread count should come back.
- In New conversation (`components/conversations/NewConversation.tsx`, opened from `components/conversations/MessagesLayout.tsx`), type part of a handle. The suggestions should float over the message box below without pushing anything down. Click one, press Escape while they show (the modal should stay open), and click into the message box (they should close).
- Choose the people of a conversation you already have, exactly. Half a second after the last name goes in, a notice should appear under the names: "You already have a conversation with ... Click here to go to that conversation instead". The link should close the modal and open that conversation. Add one more person or remove one, and the notice should go. While text is in the search box, it should stay hidden.

## Messages read when seen

- Have someone send you 30 messages in one conversation, then open it (`pages/Conversations/Show.tsx`). It should open on the "New messages" marker (`components/conversations/ChatMessages.tsx`). Without scrolling, wait a few seconds and reload: the marker should now be on the first message you hadn't scrolled to, and the conversation's unread count in the list (`components/conversations/ConversationList.tsx`) should count only those.
- Scroll to the bottom and wait two seconds. The conversation's unread count in the list should go, and the Messages count in the profile menu (`app/helpers/view_components/user_menu.rb`, shown by `components/dropdowns/LazyDropdown.tsx`) should drop by one without a reload.
- Cmd-click a conversation with unread messages so it opens in a background tab, wait, then reload the list in your first tab: it should still be unread. Switch to the background tab, wait two seconds, and reload the list again: it should be read (`components/conversations/ReadingTracker.tsx`).
- Send a reply in a conversation where the other person has sent a message you haven't loaded yet. That message should still count as unread.

## Server-only preview

- In a reply and in a new thread (`components/forum/composer/MarkdownPreview.tsx`), type `@` and a real handle, some `[math]\frac{1}{2}[/math]`, a code block and a heading. About half a second after you stop typing, the preview should show the mention as a link and draw the rest as the published post will. While you type, the previous render should stay on screen with no blank or flash, on both the Preview tab and the side panel (`components/forum/composer/EditorBox.tsx`).
- Open a reply that has a saved draft. The preview should fill in straight away, without waiting for a pause.
- In the network panel, type steadily for a few seconds and check that `POST /api/v2/forum/markdown/preview` goes out only when you pause, and that no `marked` or `render-preview` chunk loads when a composer opens (`components/forum/composer/MarkdownEditor.tsx`).

## Messages arrive live

- Open the same conversation as two people in two browsers (`pages/Conversations/Show.tsx`). Send a message from one. Within a second or two it should appear at the bottom of the other, with no reload, and the conversation's row in both lists (`components/conversations/ConversationList.tsx`) should show it as the latest message (`hooks/conversations/use-conversation-updates.ts`, `ConversationsChannel`).
- Edit and delete a message from one browser. The other should show the change without a reload.
- With a different conversation open in the second browser, send a message from the first. Only the list in the second browser should change: that conversation moves to the top with an unread count.
- On a phone-width window, stay on the list (`pages/Conversations/Index.tsx`) and have someone start a new conversation with you. It should appear at the top of the list.
- Send a reply and check it shows once in your own window, not twice (`pages/Conversations/Show.tsx`).
- As a third person who isn't in the conversation, keep `/messages` open while the others write. Nothing on your page should change.

## Deleting

- As the author, delete one of your replies (`post/DeletePostButton.tsx`, `post/DeletePostModal.tsx`): the modal says it can't be undone, the reply leaves the page, a "Post deleted." toast shows (`layout/ForumLayout.tsx`), and a reply that pointed at it no longer says "replying to". Reload and check it is still gone and the thread's counts in the side box (`thread/ThreadGlance.tsx`) went down.
- Delete the last reply in a thread, then post a new reply: the new reply's number (in its link) is one higher than the deleted one's, never the same.
- As the author of a thread where every reply is your own, delete the opening post: the modal says "Delete this thread?", the browser goes to the category's list and a "Thread deleted." toast shows there.
- As the author of a thread where someone else has replied, delete the opening post: the modal says the replies stay, and the post turns into "This post has been deleted" (`post/HiddenPostPlaceholder.tsx`) for you, for another user and for a moderator, with the replies still there.
- As a moderator, delete someone else's opening post in a thread with replies: the modal's button says "Delete thread and replies" and its text says all the replies will be deleted too, and the browser goes to the category.
- As a moderator, delete a flagged or reported post from its "This post needs checking" band (`post/PostModerationNote.tsx`): a modal asks first (`post/DeletePostModal.tsx`), and for an opening post it says the whole thread and all its replies will be deleted. A toast confirms it, and for an opening post the browser goes to the category. Report another post, delete it with its own Delete button, and check it leaves the Review posts page (`pages/Moderation/ReviewPosts`).
- On the Review posts page (`pages/Moderation/ReviewPosts/Index.tsx`, `components/moderation/PostCard.tsx`), press Reject Post on a flagged forum reply, then on a flagged opening post with replies: a modal asks first, and says the reply will be deleted, or that the whole thread and all its replies will be deleted.
- As a moderator, press Approve on a post by an author in purgatory, and Disable user on a flagged post (`post/PostModerationNote.tsx`): each asks in a dialog (`common/PostDialog.tsx`), not a browser prompt. Delete one of your own messages in a conversation (`conversations/MessageItem.tsx`): it asks in the same dialog. On the moderation pages, Permanently Approve User and Disable User on Users to check and Review posts (`components/moderation/UserCard.tsx`, `PostCard.tsx`), Disable and Enable on the Users page (`pages/Moderation/Users/Index.tsx`) and Remove on Blocked domains (`pages/Moderation/BlockedDomains/Index.tsx`) each ask in the same dialog (`components/moderation/ConfirmDialog.tsx`). Edit a post, change it, then press Edit on another post: the dock asks in the dialog before losing the changes (`composer/ReplyDock.tsx`). Check the dialogs in the light and dark themes on the moderation pages and in conversations.
- As a moderator on any thread, press Delete thread at the bottom of the moderators' box (`thread/ModeratorControls.tsx`, `thread/DeleteThreadButton.tsx`): the modal says all the replies will be deleted too, and the browser goes to the category.
- As the author of a thread whose opening post you deleted, have the other people's replies deleted. Delete thread should then appear on the "This post has been deleted" placeholder (`post/HiddenPostPlaceholder.tsx`), and it should delete the thread.
- Get some reputation for helping in a thread (`components/journey/Contribution.tsx`), then have a moderator delete the thread. The token still shows in your reputation list, in English and in another language, with no link.
- As a reader, read a thread, then have a disabled user's reply or a reply waiting for Jev added to it. The thread should not show as unread in the list (`threads/ThreadRow.tsx`) or in the Unread tab.
- Flag a thread's opening post, then have someone else reply to it. As another user, the thread should be in the lists, its opening post should say "This post has been hidden while it gets checked by moderators." and the reply should show as normal. Without a reply from someone else, the thread stays out of the lists. As its author, delete the flagged opening post: the thread should be back in the lists.
- After deleting your opening post in a thread with replies, the thread's row in the list (`threads/ThreadRow.tsx`) and its side box (`thread/ThreadTimeline.tsx`) count the replies correctly.
- As another user, open a thread with a flagged reply and a reply by a disabled user (`thread/ThreadView.tsx`): the flagged reply shows "This post has been hidden while it gets checked by moderators.", and the disabled user's reply doesn't show at all. Moderators still see both.
- Disable a user who started a thread that someone else has replied to. As another user, the thread stays in the lists, its opening post says "This post has been deleted", and the reply shows as normal.
- As the author of a thread whose opening post you deleted, with replies from you and one other person, have that person delete their reply: the thread is deleted, and the other person's browser goes to the category with "Thread deleted.".
- As the author, delete the opening post of a thread whose only reply from someone else is waiting for Jev: the dialog says "Delete this thread?" and the thread goes.
- Open a link to a deleted post's number (`thread/ScrollToPost.tsx`): the page where it was opens and scrolls to the post after it.

## Seeds for checking

- Run `TESTER=<your handle> bin/rails forum:seed_dev messages:seed_dev` on your development database (`lib/forum_dev_seed.rb`, `lib/forum_check_seed.rb`, `lib/messages_dev_seed.rb`).
  It should finish without errors, and `FORUM_CHECKS.md` lists a thread or conversation for each thing to check, with the state to set with `bin/forum-check-state`.

## Moderators deleting an opening post

- As a moderator, click the bin on someone else's opening post in a thread where another person has replied (`post/DeletePostButton.tsx`): the modal says "Delete this post?" with "Delete post", and the thread and its replies stay, with "This post has been deleted" in the opening post's place.
- As a moderator, click the bin on someone else's opening post in a thread with no replies, or only the author's own: the modal still says "Delete this post?" and "Delete post", says the thread will be deleted with it, and the page goes to the category with "Thread deleted.".
- As a moderator, use Delete on the "This post needs checking" band of a flagged opening post (`post/PostModerationNote.tsx`), once in a thread with someone else's reply and once without: the first keeps the thread and shows the placeholder, and the second goes to the category.
- On the Review posts page (`components/moderation/PostCard.tsx`), click Reject on a flagged opening post: the modal says the thread and its replies will stay when someone else has replied, and that the whole thread will be deleted when nobody has. Check the thread afterwards.
- Delete thread in the Moderator Controls panel (`thread/ModeratorControls.tsx`, `thread/DeleteThreadButton.tsx`) still deletes the whole thread with its replies.
- In the Moderator Controls panel's Posts section, Move posts has no hint text under it.

## Moderation pages in other languages

- Switch the site to another language (for example German) and open Review posts, Users to check, Users and Blocked domains (`pages/Moderation/*/Index.tsx`, `components/moderation/*`). Until translations arrive the text stays English, and nothing should show a raw key such as `rejectConsequence.hidden`.
- On Review posts, check the queue stepper, the "Posted ..., flagged ..." line, the reasons list with a reporter's history (`components/moderation/Reason.tsx`), and the three confirmation dialogs (`ConfirmDialog.tsx`).
- On Users to check, check the "In purgatory, 3 days ago" status (`UserCard.tsx`), the stats row, "N other recent posts" and the moderation history lines.
- Approve, reject, disable, block and unblock something: the message that appears at the top comes from `config/locales/moderation/en.yml`, and so do each post's label and context line ("Mentoring post to bob on Ruby: Two Fer", `Forum post in “title”`).

## Discourse import review fixes

- Before the real run, check these against the restored copy of Discourse's database, because the tests only use the import's fixtures:
  - `SELECT count(*) FROM post_revisions WHERE hidden`, then open a post with a hidden revision on the imported forum and check its "Edited" history (`components/forum/post/PostRevisionsModal.tsx`) leaves out both the hidden text and the text after it.
  - `SELECT value FROM site_settings WHERE name = 'edit_history_visible_to_public'`. If it says `f`, no imported post will have an "Edited" history.
  - `SELECT c.slug, p.slug AS parent FROM categories c LEFT JOIN categories p ON p.id = c.parent_category_id WHERE c.read_restricted OR p.read_restricted`. If any of these goes into a public category in `CATEGORIES`, the import will stop and name it.
  - `SELECT g.name, count(DISTINCT tag.topic_id) AS topics, (SELECT count(*) FROM group_users gu WHERE gu.group_id = g.id) AS members FROM topic_allowed_groups tag JOIN groups g ON g.id = tag.group_id GROUP BY g.id, g.name`. Every member of each group listed will join that group's conversations, so a large group will make a large conversation.
  - `SELECT external_id, count(*) FROM single_sign_on_records GROUP BY external_id HAVING count(*) > 1`, for the Exercism users with two Discourse accounts.
  - The `removed`, `topics_sent_to_groups` and `topics_with_one_person` counts in each import's report.
- After a trial import, open `/forum` (`pages/Forum/Threads/Index.tsx`) at full width and check that the People column (`threads/ThreadRow.tsx`) shows avatars on imported threads without running `forum:update_posters`.
- Open an imported post that mentions someone who changed their Exercism handle since, and check the mention links to their profile under the new handle (`pages/Forum/Threads/Show.tsx`). Check a quote from someone with a full name on Discourse says "@handle wrote:".
- Open imported posts with C++ or Rust paths such as `Foo::x::Bar`, shell text with `$$`, and indented code blocks, and check each reads as on Discourse.
- Make a thread on the forum in development and run the import: it should stop with `ForumInUseError`. Write a message at `/messages` and run the messages import: it should stop with `MessagesInUseError`.

## Moderation and hidden posts

- Signed out, search for the title of a thread whose opening post is flagged (or whose author is in purgatory or disabled) and which someone else has replied to (`pages/Forum/Search/Index.tsx`, `components/forum/search/SearchResults.tsx`): the result shows the title with no excerpt. As a moderator, the same search shows the excerpt.
- Mark someone's reply as the resolution, then flag it or disable its author. Signed out, the resolution box under the opening post (`post/AnswerBox.tsx`) shows no author and no text.
- Put a user in purgatory who has a thread of their own, a thread someone else replied to, and a reply in someone else's thread, then reset their account from Settings. Their own thread is gone, the replied-to thread shows "This post has been deleted" in place of the opening post, and their reply is gone. Nothing they wrote shows under the ghost user.
- On Naughty Users (`pages/Moderation/Users/Index.tsx`), try to disable the ghost user (`exercism-ghost`): it is refused. Flag a post by the ghost user: it stays visible and appears on Review posts.
- As a maintainer admin, report a post in Building Exercism > Maintainer admins. A moderator who isn't a maintainer admin sees nothing for it on Review posts (`pages/Moderation/ReviewPosts/Index.tsx`), and the "Posts to check" count in the sidebar (`components/admin/AdminNav.tsx`) leaves it out. A moderator who is also a maintainer admin, or an admin, sees it.

## Links, sitemap and posts to check

- Open the site header's Discover menu and click Forum (`app/helpers/view_components/nav_helpers/nav_submenus.rb`): it goes to `/forum` in the same tab, with no external-link icon. Switch the site to German first: it goes to `/de/forum`.
- Click the forum buttons and links on the Community page (`app/views/community/show.html.haml`), Settings > Integrations with Discord linked (`app/views/settings/integrations.html.haml`), the Get Help panel in the editor (`components/editor/GetHelp/GetHelpPanelComponents/GetHelpPanelCommunityHelp.tsx`), the footer's "add a language" text (`app/views/components/footer/shared.html.haml`), the Insiders FAQ (`app/views/insiders/external.html.haml`) and a track page's "learn more" about trophies (`app/views/tracks/show/_summary_article.html.haml`): each goes to the new forum.
- On the old challenge pages (`app/views/challenges/12in23.html.haml`, `functional_february.html.haml`, `mechanical_march.haml`) and the admin track categories page (`app/views/admin/track_categories/index.html.haml`), the thread links open the imported threads once the import has run.
- Tooltips across the site have the new card style from `app/javascript/components/misc/Tooltip.tsx` and `app/css/tooltips/generic.css`, in light and dark mode. Hover the exercise and concept widgets on a track page, the trophies, the status dots in the student's exercise list, a contributing task, and the locked tooltips on community solutions and dig deeper (`app/views/tracks/community_solutions/tooltip_locked.html.haml`, `app/views/tracks/dig_deeper/tooltip_locked.html.haml`): the card, border, shadow and arrow look right, and the text is readable.
- As a moderator, open a thread with more than one page where a flagged post is on another page: the moderators' box (`thread/ModeratorControls.tsx`) counts it. Approve a flagged post from its band (`post/PostModerationNote.tsx`) and the count goes down; delete one and it goes down too.
- View the source of a thread's second page (`?page=2`): its canonical link is the `?page=2` URL. A post's URL on that page has the same canonical link.

## Private messages review

- Open a conversation with more than 50 messages (`bin/rails messages:seed_dev` adds some) at `/messages/:id` (`pages/Conversations/Show.tsx`, `components/conversations/ChatMessages.tsx`). Scroll up: earlier messages load under the spinner and the message you were reading stays in place, with no buttons for pages. Jump to top goes to the very first message. The count in the header is the whole conversation's.
- Open the same conversation as two users in two browsers. Send, edit and delete messages as one, and check that the other sees each change without the page reloading. Scroll up in the second browser while the first sends: the second stays where it is and Jump to latest shows. At the bottom, the new message comes into view.
- Open a conversation with new messages, and check that "New messages" stays above the first one while you read, and goes once you reply.
- Turn the network off in the browser's dev tools for a while, send messages from the other browser, then turn it back on. The missed messages appear.
- Reset an account that is in a group conversation, then open that conversation as someone else: their messages are gone, the rest stay, and the conversation is still in the list.
- Send a message to someone, and check (in Sidekiq or the mail preview) that their email waits ten minutes, and doesn't go if they read the message, or you delete it, within that time.

## Review fixes: what users see

- Start a thread whose title is too short through the API or a stale page, and check the composer (`components/forum/composer/Composer.tsx`) shows the server's sentence, such as "Title is too short", in the alert, not a generic failure (`utils/forum/api.ts`).
- As a moderator, report a trusted user's post, then open its thread (`components/forum/post/Post.tsx`): the post has its amber band with Approve and Delete (`post/PostModerationNote.tsx`) and its usual Reply, Like and Edit actions (`post/PostActions.tsx`).
- As a moderator, move the last reply out of a thread whose opening post its author deleted (`thread/MovePostsModal.tsx`): the source thread is gone from the list. Move a post someone replied to into another thread: neither thread shows an "in reply to" link pointing at an unrelated post.
- With the network tab set to block `/forum/search` requests for the filters, open the search modal from the forum bar (`search/QuickSearch.tsx`, `search/SearchModal.tsx`) and open its filters: they say they couldn't load and offer Try again, and the browser stays on the page (`search/FilterFields.tsx`).
- Search for `#include` and `@Override` on `/forum/search` (`pages/Forum/Search/Index.tsx`): threads with those words come back. `#programming` and `@<a real handle>` still filter.
- Post `<video src="https://example.com/a.mp4"></video>`, `<audio src="https://example.com/a.mp3"></audio>` and `<a href="https://example.com">x</a>`: the media is gone, and the link has `rel="nofollow"` (`post/MarkdownContent.tsx` shows the HTML).
- Post images from another site written as `![](HTTPS://IMG.EXAMPLE.COM/a.png)`, `![](<https://host/a b.png>)` and as a reference (`![x][r]` with `[r]: https://...`): after the background job runs, each shows as an image, not a link.
- Paste a large image into the composer (`composer/CodeMirrorEditor.tsx`) and press Post straight away: the composer says to wait for images to finish uploading, and posts once the upload is done.
- Signed out, open a list with a thread whose opening post is being checked and which someone else replied to (`threads/ThreadRow.tsx`): the row has no "Started by" line and no avatar for the hidden author. In German, a post by a deleted user shows the translated name.
- Open `/forum?page=99999999999999999999`, `/forum?page[a]=1`, `/forum/t/<slug>/<id>/99999999999999999999` and `/forum/search?q[a]=1`: each shows a page, not an error.
- The lines above about old URLs redirecting (`/forum/c/...`, `?track=` on a list, `/forum/bugs-and-problems` and `/de/forum/bugs-and-problems`) no longer apply. Those redirects were removed, because those URLs only existed on this branch.

## Review fixes: storage and performance

- Rename a text file to `notes.png` and upload it in the composer (`components/forum/composer/CodeMirrorEditor.tsx`): the composer shows that it must be a PNG, JPEG, GIF, WebP or SVG image. A real PNG, JPEG, GIF, WebP and SVG still upload.
- Type `@` and a few letters of a handle in the composer, and in the New conversation search on `/messages` (`components/conversations/`): the suggestions still come up, ignoring case.
- Delete a long thread you started (with no replies from others) from the thread page (`components/forum/thread/`): it goes, and the page moves to its category. On a reputation page of someone who earned forum reputation in a deleted thread, the token shows without a link once Sidekiq has run.
- Open `/moderation` review posts (`pages/Moderation/`) with reports about a forum post, a mentoring post, a mentoring request and a solution comment: each card shows its context and link as before.
- As a moderator, move a thread with a track (`components/forum/thread/` moderators' box) to Off-topic: the track picker no longer applies, and the thread keeps its track and exercise.
- Open `/forum/support/<an inactive track's slug>`: it is a 404. The track pickers list only active tracks, as before.
- Write two posts in one thread, each with a footnote `[^1]` (`components/forum/post/MarkdownContent.tsx`): clicking each post's reference goes to that post's own note, and the note's back link returns to its own reference.

## Markdown in posts and messages

- Run `bin/rails messages:rerender` in development. Open a conversation at `/messages` (`pages/Conversations/Show.tsx`, `components/conversations/MessageItem.tsx`) and send a message with `[math]\frac{1}{2}[/math]` inline, `[math]` on a paragraph of its own, an image from another site (`![cat](https://upload.wikimedia.org/wikipedia/commons/3/3a/Cat03.jpg)`), and `<a href="/x" class="btn-primary" style="color:red">x</a>`. The math draws with KaTeX, the image shows as a link, and the HTML link has no button style or colour.
- Open New conversation (`components/conversations/NewConversation.tsx`) and type the same text. The preview beside the editor (`components/forum/composer/MarkdownPreview.tsx`) should match the message once it is sent, including the math and the image link, and a `@handle` should stay plain text, as it does in the sent message.
- In a forum reply (`components/forum/composer/ReplyDock.tsx`), write 21 short expressions such as `[math]x_1[/math]` in a row. The preview and the posted reply draw the first 20, and the 21st shows as `[math]x_21[/math]` text. Do the same with one expression over 500 characters, and with `[math]\def\a{x}\a[/math]`: both show as the text you wrote.
- On `/forum/t/check-math/900004` (`FORUM_CHECKS.md`), check that the math still draws as before, in the light, sepia and dark themes.

## Thread list speed and the Discourse import

- Signed in as a bootcamp member, a moderator and a maintainer admin in turn, open `/forum`, `/forum/programming` and `/forum?order=top` (`pages/Forum/Threads/Index.tsx`). Each sees the same categories in the cards as before (Bootcamp, Moderators and Maintainer admins as their roles allow), with the same unread and new counts, and the lists load faster.
- Run the Discourse import again on a copy of the forum database. Topics 29, 30, 31, 33, 86560, 86561 and 86562 are counted under `left_out`, and `failed` no longer lists them.

## Code block height

- Open a thread with a very long code block, such as http://local.exercism.io:3020/forum/t/107252 in the local import database. The block (`components/forum/post/MarkdownContent.module.css`) should stop at 80% of the window height and scroll up and down inside itself, with the language header and Copy button staying at the top. A long line still scrolls sideways. Short blocks keep their natural height. Check the same in a private message (`components/conversations/MessageItem.tsx`) and in the composer preview (`components/forum/composer/MarkdownPreview.tsx`).

## Signed-out visitors on a thread

- Signed out, open a thread (`pages/Forum/Threads/Show.tsx`). Each post's actions (`components/forum/post/PostActions.tsx`) show Copy link and, if the post has likes, the heart with its count as plain text (`components/forum/post/LikeButton.tsx`), with no hover or click. A post with no likes shows no heart. There is no Flag or Reply on any post, and selecting text shows no Quote (`components/forum/thread/QuoteSelection.tsx`).
- At the bottom, "Reply to this thread" (`components/forum/thread/ThreadView.tsx`) is still there in an open thread and takes you to sign in, then back to the reply page. A locked thread shows no button.
- Signed in, check Flag, Reply, Like and Quote work as before.

## Thread list queries

- Signed in as an ordinary member (not a moderator), open `/forum`, `/forum/programming`, `/forum/support/translation`, `/forum?order=top`, `/forum?filter=unread` and `/forum?filter=new` (`pages/Forum/Threads/Index.tsx`). The Unread and New counts in the tabs (`components/forum/threads/ThreadListTabs.tsx`) match the number of threads each tab lists, and the counts on the category cards (`components/forum/threads/CategoryCards.tsx`) are the same as the tabs' counts on that category's list.
- Choose a track, or tick a choice such as "Started" in the Filter dropdown (`components/forum/threads/ThreadFilterMenu.tsx`): the tabs' counts change to follow the filter, and the cards' counts stay the same.
- Put a member who started a thread into purgatory from `/moderation` (`pages/Moderation/`), then, signed in as another member, check that their threads nobody else has replied to are missing from `/forum` and its counts. Flag the opening post of another thread: it leaves the list for everyone but its author and moderators. Reply to it as a third member, and it comes back.
- On the lists and on `/forum/search?q=ruby` (`pages/Forum/Search/Index.tsx`), the People column (`components/forum/threads/ThreadRow.tsx`) and each row's author and last poster show the right avatars and link to the same profiles as before.

## Watchers count

- Open a thread (`pages/Forum/Threads/Show.tsx`) and note the "N watching" number in the header (`components/forum/thread/ThreadNumbers.tsx`). Toggle the eye button (`components/forum/thread/ThreadWatchToggle.tsx`) on and off: the number goes up by one and back down, and stays right after a reload. Muting a thread you were watching also takes one off. The number is now stored on the thread (`watchers_count`) in place of counted on each view.

## Thread visibility flag and post counts

- Run `bin/rails db:migrate` and `bin/rails forum:seed_dev`, then open `/forum` (`pages/Forum/Threads/Index.tsx`) signed out, as a member, as `check-purgatory-author` and as a moderator (`bin/forum-check-state`). The "Check:" threads for purgatory, disabled authors, waiting for Jev and flagged opening posts should be listed or missing exactly as `FORUM_CHECKS.md` describes, and the category cards' counts (`components/forum/threads/CategoryCard.tsx`) should match.
- As `check-moderator`, flag the opening post of a thread with no replies from others, then sign out and check it leaves the list, and that its URL still opens with "This post has been hidden while it gets checked by moderators." (`components/forum/post/HiddenPostPlaceholder.tsx`). Approve it from the post's moderation band (`components/forum/post/PostModerationNote.tsx`) and check it comes back.
- Disable a user who has replied to threads on the "Users to check" page, and check that the reply counts in the list (`components/forum/threads/ThreadRow.tsx`) and "Thread at a glance" (`components/forum/thread/ThreadNumbers.tsx`) drop by their replies once the background job has run. Enable them again and check the counts come back.
- As an untrusted user, reply to a thread. Signed out, the thread's reply count and page count (`pages/Forum/Threads/Show.tsx`) should leave the reply out until Jev passes it, and the author should see their reply on the page.

## Unread counts from the last post everyone sees

- Run `bin/rails db:migrate`, then sign in as the tester (the seeds' `TESTER`, as a `member`) and open `/forum` (`pages/Forum/Threads/Index.tsx`). The unread numbers on the category cards (`components/forum/threads/CategoryCard.tsx`), the Unread tab's count, the Unread list and each row's unread marker (`components/forum/threads/ThreadStateMarker.tsx`) should match what they showed before the migration.
- As an untrusted user, reply to a thread that the tester (the seeds' `TESTER`, as a `member`) has read to the end. As `check-student`, the thread should not show as unread while Jev checks the reply. As `check-moderator`, having read the thread to the end, it should show as unread with a marker of 1, and clicking the row (`components/forum/threads/ThreadRow.tsx`) should open at the reply.
- As the untrusted author, the thread should not show as unread after posting the reply.
- Search for `in:unseen` on `/forum/search` (`pages/Forum/Search/Index.tsx`) as the tester (the seeds' `TESTER`, as a `member`) and check the results match the Unread list.

## Moderators' unread counts, posts to check and flagged threads

- As `check-moderator`, open `/forum` (`pages/Forum/Threads/Index.tsx`). The unread numbers on the category cards (`components/forum/threads/CategoryCard.tsx`), the Unread tab and each row's marker (`components/forum/threads/ThreadStateMarker.tsx`) should look as before. A thread read to the end whose last post was then deleted now shows in the moderator's Unread list, with no number on its marker.
- As `check-moderator`, open a thread with a flagged post, a post by an author in purgatory and a reported post. The box beside the thread (`ModeratorControls`) should count all three, and the amber bands (`components/forum/post/PostModerationNote.tsx`) should match.
- Flag the opening post of a thread with no replies from others. Signed out and as the tester (the seeds' `TESTER`, as a `member`), its URL should now be a 404 (this replaces the "its URL still opens" check under "Thread visibility flag and post counts"). Its author and `check-moderator` should still open it, and once someone else's reply is shown as normal, everyone should open it, with the opening post as "This post has been hidden while it gets checked by moderators." (`components/forum/post/HiddenPostPlaceholder.tsx`).

## Threads by authors in purgatory

- Start two threads as an untrusted member, and reply to one of them as someone else. Then put the member in purgatory by flagging one of their posts. As another member, the thread with the reply stays in `/forum` (`pages/Forum/Threads/Index.tsx`) with no author in its row, its opening post shown as being checked and the reply as normal (`components/forum/post/HiddenPostPlaceholder.tsx`). The other thread is a 404 and missing from lists and counts. As the author and as a moderator, both open. Approve the member as a moderator: both threads show to everyone as normal.
- Run the seeds and follow checks 51 and 52 in `FORUM_CHECKS.md`, which now use "Check: Thread by an author in purgatory" (900041) and "Check: Thread by an author in purgatory with no replies" (900042).

## Forum checks with one signed-in tester

- Run `TESTER=<your handle> bin/rails forum:seed_dev messages:seed_dev`, then `bin/forum-check-state <your handle> moderator` and `member` (`bin/forum-check-state`, `lib/dev_seed.rb`).
  Each command should finish in under a second, and a reload should show the Moderator Controls box (`components/forum/thread/ModeratorControls.tsx`) on `/forum/t/check-move-posts-yourself/900026` only as a moderator.
- Work through a few checks in `FORUM_CHECKS.md` with a Claude Code session, as its first section describes, and check that it records each result in `~/forum-checks-progress.md`.
- Open `/forum/t/check-code-blocks/900002` and `/messages/900006`, and check that the 120-line code blocks stop at 80% of the window's height (`components/forum/post/MarkdownContent.module.css`).

## The automation's API reads and the system user's permissions

- There is nothing new to see in a browser.
  The changes are API endpoints for the automation, and `exercism-agent` gets every forum permission.
- Sign in as the system user (user 1) in development and open `/forum` (`pages/Forum/Threads/Index.tsx`).
  The Maintainer admins, Moderators and Bootcamp areas should all be listed, and the Moderator Controls box (`components/forum/thread/ModeratorControls.tsx`) should show on a thread.
- With a token for any user, a GET of `/api/v2/forum/threads?category=support/translation` on the development server, with an `Authorization: Bearer <token>` header, should list that user's visible Translation threads, and `/api/v2/forum/posts?since=latest` should return no posts and a `next_since`.
- With your own token, call `/api/v2/conversations?updated_since=<a recent time>` and `/api/v2/conversations/<id>/messages` for a conversation with an unread message, then open `/messages` (`pages/Conversations/`).
  The conversation should still show as unread.

## Track filter only for Exercises & Content, and a language for Translation

- On `/forum`, choose "Bugs, problems and questions" (`components/forum/threads/CategoryCards.tsx`).
  With All areas, Questions, Accessibility, Account and Other, the card has no track dropdown.
  With Exercises & Content it has the track dropdown, and the address bar shows `/forum/support/exercises-and-content`.
  With Translation it has a language dropdown ("Any language" and each language the site is served in, such as "Deutsch (German)") in place of the track dropdown (`components/forum/common/LocalePicker.tsx`).
- Choose a language: the address bar shows `/forum/support/translation/pt-BR`, the heading ends with the language (`pages/Forum/Threads/Index.tsx`), and the pinned glossary thread is first.
- Open `/forum/support/content` and `/forum/support/content/ruby?order=top`: each redirects to the same list under `/forum/support/exercises-and-content`.
  `/forum/support/ruby` and `/forum/support/translation/ruby` are 404s.
- From a language's list, start a new thread (`components/forum/composer/NewThreadFields.tsx`): the Language dropdown is filled in, and there is no Track or Exercise dropdown.
  Change the category to Exercises & Content, and the Track and Exercise dropdowns take its place.
- As a moderator, open a Translation thread (`components/forum/thread/ModeratorControls.tsx`): the box has a Language dropdown and no Track or Exercise.
  Change the language, and the breadcrumbs (`hooks/forum/use-forum-crumbs.ts`) and the Language line in "Thread at a glance" (`components/forum/thread/ThreadGlance.tsx`) follow.
- Search for `locale:pt-BR` (`components/forum/search/SearchBox.tsx`): it becomes a bubble and finds only Brazilian Portuguese Translation threads.
- After a trial import, check that topics from Discourse's `i18n-<locale>` categories have their language, such as `/forum/support/translation/pt-BR` listing the old `i18n-pt-br` topics.

## Threads keep their track in every category

- After a trial import, open Announcements (`pages/Forum/Threads/Index.tsx`).
  Each announcement of a new track shows its track's icon in its row (`components/forum/threads/ThreadRow.tsx`).
- Open one of those announcements: "Thread at a glance" (`components/forum/thread/ThreadGlance.tsx`) shows the track, without a link.
- As a moderator, move a Programming thread with a track to Off-topic (`components/forum/thread/ModeratorControls.tsx`).
  The Track and Exercise dropdowns go, and the row in the Off-topic list still shows the track.
  Move it back to Programming, and the dropdowns show the same track and exercise.
- In the composer (`components/forum/composer/NewThreadFields.tsx`), choose Programming and a track, then switch to Off-topic and create the thread.
  The new thread has no track.

## Emoji and track shortcodes

- Run `bin/rails db:migrate`: it adds `forum_threads.title_html` and fills it for development's threads.
- Then run `bin/rails forum:rerender_posts` and `bin/rails messages:rerender`, so old posts and messages show their shortcodes as emoji.
- Try checks 85 to 88 in `FORUM_CHECKS.md`: the menu is `components/forum/composer/EmojiMenu.tsx`, opened by `components/forum/composer/CodeMirrorEditor.tsx`, and titles show through `components/forum/common/ThreadTitle.tsx`.
- Check the track icons' size and position in posts (`components/forum/post/MarkdownContent.module.css`) and in titles (`components/forum/common/ThreadTitle.module.css`), in the light, sepia and dark themes.
- After a trial import, open an old post that used emoji such as `:slight_smile:` or `:track_python:`: it shows 🙂 and Python's icon.

## The import leaves out empty translation topics and unpins everything

- After an import, open Translation (`pages/Forum/Threads/Index.tsx`).
  The "[German Review] Glossary" style threads that nobody replied to are gone, and no imported thread shows a pin.

## The [math] and KaTeX speed tests no longer time themselves

- This changes tests only, so there is nothing to try in a browser.

## The import sends no forum or message emails, and brings "watching first post" across as a category watch

- Before the real run, run a trial import with Sidekiq running and mail going to a catcher, then let the queues empty.
  The only emails should be badge ones (someone helped on Discourse getting the Contributor badge), and `User::Notification.where.not(type: %w[User::Notifications::AcquiredBadgeNotification User::Notifications::AddedToContributorsPageNotification])` in a console should have the same count as before the import.
- Pick someone who had a category on "Watching First Post" on Discourse, and check that the category's page shows it as watched for them (`components/forum/threads/CategoryWatchToggle.tsx`).

## Switches to open the forum and messages

- Run `bin/rails db:migrate`: it adds `forum_enabled` and `messages_enabled` to `site_settings`, and turns both on in development.
- Open http://local.exercism.io:3020/admin/site_settings (`app/views/admin/site_settings/edit.html.haml`) and turn off "Open the forum".
  In a private window, signed out, `/forum` and `/api/v2/forum/threads` are 404s.
  Signed in as an admin, `/forum` works.
- Turn off "Open private messages".
  Signed in as a non-admin, `/messages` is a 404 and the profile menu (`app/helpers/view_components/user_menu.rb`) has no Messages item.
  As an admin, `/messages` and the Messages item still work.
- Turn both back on and check that `/forum`, `/messages` and the links work again straight away.

## The forum says "resolved" and "resolution" everywhere

- Open a list with a resolved thread (`components/forum/threads/ThreadRow.tsx`, `common/StatusTag.tsx`). The tag says "Resolved". Open the Filter dropdown (`threads/ThreadFilterMenu.tsx`). It has "Unresolved" and "Resolved", and choosing one changes the address to `?status=unresolved` or `?status=resolved`. An old `?status=solved` link still works and shows "Resolved" ticked.
- With a filter that matches nothing (Resolved, in a category with no resolved threads), the empty message says "No resolved threads here" (`threads/EmptyThreads.tsx`).
- As a thread's author, hover over a reply. The action says "Mark as the resolution" (`post/PostActions.tsx`). Once it's marked, the tag says "Marked as the resolution" and turns into "Unmark as resolution" on hover (`post/AnswerTag.tsx`). Unmark it, and the tag says "No longer the resolution".
- Under the opening post, the box says "Resolved by <author>" and "Jump to post" on the right (`post/AnswerBox.tsx`). In "Thread at a glance" (`thread/ThreadGlance.tsx`) the status is "Resolved" or "Unresolved".
- Quote the resolution in another reply, and the quote's header says "Resolution" (`utils/forum/post-quotes.ts`).
- In the search box (`search/SearchModal.tsx`, `search/AdvancedSearch.tsx`), the status choices are Resolved and Unresolved, and the help (`search/SearchHelp.tsx`) lists `status:resolved` and `status:unresolved`. Searching `status:solved`, `status:unsolved` or `status:answered` still works.

## Nicole's notes: plain code, footnotes, math the forum won't draw, and the thread on a phone

- Run `bin/rails forum:rerender_posts` (or reseed with `TESTER=<your handle> bin/rails forum:seed_dev`) so the posts' HTML is rendered again, then work through checks 1, 3, 6, 8, 9 and 64 in `FORUM_CHECKS.md`.
- On `/forum/t/check-code-blocks/900002`, the plain block's bar has only the Copy button (`app/javascript/utils/forum/code-blocks.ts`).
- On `/forum/t/check-markdown-formatting/900001`, the footnote number is small and raised, and the notes sit under a line in smaller grey text (`app/javascript/components/forum/post/MarkdownContent.module.css`).
- On bob's reply on `/forum/t/check-math/900004`, the 21st expression, the long one and the one with `\def` show as their TeX in inline code, with no `[math]` (`app/commands/markdown/insert_math.rb`).
- On `/forum/t/check-mentions-and-quotes/900006`, post 4's "replying to bob" is a small line above its text (`app/javascript/components/forum/post/Post.tsx`).
- At phone width, on `/forum/t/check-long-thread-that-paginates/900007?page=3`, "Thread at a glance" and its counts are gone (`app/javascript/components/forum/thread/ThreadGlance.tsx`), and "Reply to this thread" fills the width under the centred pager (`app/javascript/components/forum/thread/ThreadView.module.css`).
  As a moderator, the moderators' box still shows there.
- At phone width, on `/forum`, each row shows only its title and tags (`app/javascript/components/forum/threads/ThreadRow.tsx`).

## Footnote links move the page only as far as they need to

- On `/forum/t/check-markdown-formatting/900001`, with the opening post's footnote and its note both on screen, click the number (`app/javascript/utils/forum/footnotes.ts`, `components/forum/post/MarkdownContent.tsx`).
  The page doesn't move, the note is highlighted for a moment, and the address bar ends in `-fn-1`.
  Click the ↩: the page doesn't move, and the number is highlighted.
- Scroll so the note is below the bottom of the window and click the number.
  The page scrolls smoothly until the note is just in view at the bottom, not at the top of the window.
- Do the same with bob's reply: its number goes to bob's note, and its ↩ back to bob's number.
- At phone width, scroll so the number is hidden under the site header, then click the ↩: the page scrolls just far enough to show the number below the header.
- Open the reply dock (`components/forum/composer/ReplyDock.tsx`) and try a footnote whose note is hidden behind it: the page scrolls until the note is just above the dock.
- With "reduce motion" turned on in the operating system, the page moves at once, and the highlight stays for a moment and then goes, without fading.
- Try it after loading the page directly and after reaching it from the thread list.
- Load the page with a footnote's id in the address (copy it from the address bar after a click): the browser scrolls to it, and it is highlighted.

## Bare URLs in posts and messages become links

- Write a forum post containing a bare URL such as "see https://exercism.org/tracks/ruby." and check it renders as a link without the full stop (`app/javascript/components/forum`'s post and composer preview). The link shows the page's title, as "Bare links show the title of the page" describes.
- Do the same in a new private message.
- Run `bin/rails forum:rerender_posts` and `bin/rails messages:rerender` so existing posts and messages pick this up.

## Bare URLs in mentoring become links

- Post a mentoring discussion message containing a bare URL such as "see https://exercism.org/tracks/ruby." and check it renders as a link without the full stop.
- Do the same in a student's request comment (`app/javascript/components/mentoring/request/StartDiscussionPanel.tsx`, whose preview does not autolink yet) and in a representation's feedback (`app/javascript/components/mentoring/representation/right-pane/RepresentationFeedbackEditor.tsx`, whose preview does).
- Existing mentoring posts, requests and feedback keep their stored HTML until they are saved again.

## Mentoring previews match saved rendering

- In a mentoring discussion (`AddDiscussionPostForm.tsx`, `DiscussionPostEdit.tsx`), write a post containing a bare URL and open the preview. The URL should be a link, as it is once saved.
- Do the same for the request comment on `StartDiscussionPanel.tsx` and for representation feedback (`RepresentationFeedbackEditor.tsx` and the preview modal in `MentoringConversation.tsx`).
- Community solution comments (`NewCommentForm.tsx`, `CommentEdit.tsx`) still preview as before.

## Lists refresh the read state when you go Back to them

- Open the thread list (`pages/Forum/Threads/Index.tsx`), scroll down, open an unread thread and press Back. The list should be at the same scroll position and in the same order, and the thread should show as read, with the counts updated (`hooks/forum/use-refresh-on-return.ts`).
- From a thread, press Back to the list, then Forward to the thread, then click a link to a list. The list should load once, with no extra reload.

## Bare links show the title of the page

- Work through checks 89 to 91 in `FORUM_CHECKS.md` (the post's `MarkdownContent.tsx`, the composer's `MarkdownPreview.tsx` and the messages' `MessageItem.tsx`).
- A bare link to an Exercism track, exercise, published solution, profile, docs page or forum thread shows that page's title, worked out from our own data when the post or message is rendered (`Markdown::ShowLinkTitles`).
- A bare link to another site shows the address until a Sidekiq job (`LinkTitle::FetchForContent`) has fetched the page's title, and the title after that.
  The post or message doesn't update live, so a reload shows it.
- A link to an old Discourse thread (`https://forum.exercism.org/t/<slug>/<id>`) in an imported post shows the thread's title once the posts are rendered again.
- Run `bin/rails forum:rerender_posts` and `bin/rails messages:rerender` so existing posts and messages show Exercism titles.
  Nothing fetches other sites' titles for existing posts and messages.
- If a track, exercise or thread is renamed, posts keep the old title until they are rendered again.

## Posts waiting for Jev stay out of sight

- After `bin/rails forum:seed_dev`, as a plain member on `/forum/programming`, the row for "Check: Replies waiting for Jev" has no avatar for `check-waiting-for-jev` in its People column (`app/javascript/components/forum/threads/ThreadRow.tsx`, worked out by `Forum::Thread::UpdatePosters`).
- Signed in as `check-waiting-for-jev` on `/forum/t/check-thread-waiting-for-jev/900032`, the timeline in "Thread at a glance" starts with "Thread started" and names nobody (`app/javascript/components/forum/thread/ThreadTimeline.tsx`), and the opening post has no Like heart (`app/javascript/components/forum/post/PostActions.tsx`).

## Pages paint with their styles on the first load

- With Chrome's network throttled to "3G", load a conversation (`/messages/<id>`, `app/javascript/pages/Conversations/Show.tsx`), the messages list (`/messages`, `pages/Conversations/Index.tsx`), the forum (`/forum`, `pages/Forum/Threads/Index.tsx`) and a forum thread (`pages/Forum/Threads/Show.tsx`).
- The first paint should be the styled page, with no huge black icon and no blank content area before it.
- The page's own CSS and JavaScript now load from tags in the head (`inertia_page_asset_tags` in `app/helpers/inertia_helper.rb`, used by `app/views/layouts/inertia.html.haml`).
- This only shows on a production build, because the Vite dev server adds each page's CSS from JavaScript.

## Unread means watched

- Open `/forum?filter=unread` (`pages/Forum/Threads/Index.tsx`): it should list only threads you watch, and the Unread tab's count (`components/forum/threads/ThreadListTabs.tsx`) and each category card's count (`components/forum/threads/CategoryCard.tsx`) should match it.
- Find a thread you opened but don't watch, with posts after the one you read.
  Its row (`components/forum/threads/ThreadRow.tsx`) should have no unread number (`components/forum/threads/ThreadStateMarker.tsx`), and clicking it should still open it at the first post you haven't read.
- Watch it with the eye button on the thread page (`components/forum/thread/ThreadWatchToggle.tsx`), go back to the list, and it should now be in Unread with its number.
- As a moderator, no thread in Unread should open with nothing new to read, including imported threads whose last post on Discourse was a "closed this topic" note.

## Dropdown ids on server-rendered pages

- Open the thread list signed in (`/forum/off-topic?filter=unread`, `app/javascript/pages/Forum/Threads/Index.tsx`) with the browser console open, and check that React reports no hydration mismatch.
  The category, track and exercise dropdowns (`app/javascript/components/forum/common/ForumSelect.tsx`, built on `app/javascript/components/common/SingleSelect.tsx`) now get their `aria-controls` id from React's `useId` in `app/javascript/components/dropdowns/useDropdown.tsx`.
- Do the same on a thread page as a moderator, and check that each dropdown still opens, and that the arrow keys and Enter work in it.

## Moderators decide on posts waiting for Jev

- As an untrusted author, start a thread and reply in another (`app/javascript/components/forum/composer/Composer.tsx`).
  Each post has a dashed amber border and an amber band that says "This post is being checked by our moderation systems", with no buttons (`app/javascript/components/forum/post/Post.tsx`, `app/javascript/components/forum/post/PostModerationNote.tsx`).
  You can still edit and delete them (`app/javascript/components/forum/post/PostActions.tsx`).
- Before Jev has checked them (stop Sidekiq, or use the `check-waiting-for-jev` posts from `bin/rails forum:seed_dev`), open them as a moderator.
  Each has the same border and band, with Approve, Delete and Disable user.
- Click Approve on the reply: the band goes, and another member sees the reply, with the thread's reply count up by one.
  Anyone watching the thread gets the notification that waited for the check.
- Click Approve on the opening post: the thread appears in another member's lists.
- Click Delete on another post waiting for Jev: the same modal as for a flagged post asks first, and an opening post with no other replies takes its thread with it.
- Click Disable user: the same dialog as for a flagged post asks first.

## Quoting a triple-clicked paragraph

- In Chrome, Safari and Firefox, triple-click the last paragraph of a post, then a paragraph in the middle of one (`components/forum/thread/QuoteSelection.tsx`). Each time the toolbar should appear above the paragraph, and Quote should quote just that paragraph.

## Stopping calls to Discourse

- Sign in as a new user who has never posted, and post a reply in a forum thread (`components/forum/composer/ReplyDock.tsx`). If the account is trusted, check that the Discourser badge ("Joined Exercism's forum") appears at `/journey/badges` once Sidekiq has run. If the account is untrusted, check that the badge appears only after Jev passes the post or a moderator approves it.
- Check that a user whose only post a moderator rejected doesn't get the Discourser badge.
- Check that someone who already had the Discourser badge from Discourse still has it.
- Create a track in development (`Track::Create`) and check it no longer calls Discourse to make a category.

## The latest reply shows at once

- Reply to a thread that someone else started (`components/forum/composer/ReplyDock.tsx`). Without a reload, the timeline in "Thread at a glance" (`components/forum/thread/ThreadTimeline.tsx`) should end with you replying just now. The thread should be at the top of its list, with you as its last poster (`components/forum/threads/ThreadRow.tsx`). Both should show while Sidekiq is stopped, because they no longer wait for `Forum::Thread::UpdatePosters`.
- Open a thread with no replies, and one where only a reply waiting for Jev comes after the opening post. The timeline should say only who started it, with no "replied" line.
- Reply to your own thread: the timeline should say you started it and that you replied.
- Delete the last reply in a thread as a moderator. Its list row and timeline should name the reply before it straight away.

## Mermaid diagrams

- Post a reply with a ` ```mermaid ` flowchart and a sequence diagram. Each one should draw under its code block's bar, and "Show source" should switch to the source and back. Copy should copy the source (`components/forum/post/MarkdownContent.tsx`, `utils/forum/mermaid-diagrams.ts`).
- Switch between the light, sepia, dark and accessibility dark themes with a diagram on screen. The diagram should redraw in the new theme's colours, and its boxes, lines and text should be easy to see.
- Post a diagram with a syntax error. The source should stay visible, with Mermaid's message under it.
- Type a diagram in the composer (`components/forum/composer/MarkdownPreview.tsx`). The preview should draw it after a short pause. As you change it, the last drawing should stay on screen until the new one replaces it.
- Open a thread with no diagram and check in the browser's network panel that no `mermaid` file loads. Then open one with a diagram and check that it does.
- With a screen reader, a diagram should read as an image named by its type, or by its `accTitle` if it has one.
- Check that the page doesn't jump badly when a code block becomes a diagram, on a phone and on a desktop.
- On a phone, a wide diagram should scroll sideways in its box, with text that is big enough to read.

## Sorting tables

- Reply to any thread with a table of a dozen rows that has a checkbox column, such as `| Drafted? | Exercise |` with rows like `| [] | change |` and `| [x] | acronym |`. Each heading in the post shows faint up-and-down arrows (`components/forum/post/MarkdownContent.tsx`, `utils/forum/sortable-tables.ts`). Hovering a heading turns it and its arrows purple.
- Click Exercise: the rows sort A to Z and the heading keeps its up-and-down arrows, with the up arrow dark and the down arrow faint. Click it again: Z to A, with the down arrow dark and the up arrow faint. Then click Drafted?: the `[]` rows come first, still in alphabetical order, and the Exercise heading's arrows go back to both faint.
- Press Tab to reach a heading: it gets a purple focus ring, and Enter sorts by it.
- Check the headings at phone width, and in the light, sepia, dark and accessibility dark themes.
- Check that a table in the composer's preview (`composer/MarkdownPreview.tsx`) and in a private message (`components/conversations/MessageItem.tsx`) sorts in the same way.
