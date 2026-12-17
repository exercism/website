# Forum checks

This is the list of things to check by hand in the forum and in private messages.
You stay signed in as yourself the whole time.
Before each check, one command sets your own roles and moderation state to what the check needs.
The seeds create each thread or conversation in the state the check needs, so you go to it, do one thing and see whether it looks right.

## For the Claude session that walks someone through these checks

Someone on the team (iHiD, Nicole (`nicolechalmers`) or anyone else) runs a Claude Code session in this repo, and that session takes them through the checks.

1. Do the setup below with them first: ask for their handle, seed the database with it, and make sure they can sign in.
2. Each time they say "next scenario" (or anything like it), give them exactly one check from the list below.
3. Before you tell them about the check, run its state command yourself, with their handle in place of `<you>`.
4. Then tell them where to go (the full URL on http://local.exercism.io:3020), what to click, and what they should see.
5. Wait for them to say how it went.
6. Record the result in `~/forum-checks-progress.md` (outside the repo, so nothing gets committed): the check's number and title, then "passed" or what was wrong, in their words.
7. Before giving a check, read that file, so a later session picks up where the last one stopped.
8. When a check says "Reseed afterwards", tell them it changed the data, and run the seed command again before the next check that uses that thread or conversation.
9. Never change code, commit or push anything unless they ask you to.

## Setting up

### The development database

1. Your development database needs the users and tracks from `db:seed`.
   If it doesn't have them yet, run `bin/rails db:setup` once.
2. Run `bin/rails db:migrate` after each pull.
   The forum and private messages are open to everyone only while their switches are on at http://local.exercism.io:3020/admin/site_settings.
   Development databases have both on, and both seeds turn them on again.
3. Seed the forum and messages, naming yourself as the tester:

   ```
   TESTER=<your handle> bin/rails forum:seed_dev messages:seed_dev
   ```

   The forum seed deletes every forum row and starts afresh.
   The messages seed only replaces the conversations of its own `check-pm-` users.
   If no user has your handle, the seed creates you, with the email `<handle lowercased>@example.com` and the password `password`.
   If you already exist, the seed keeps your account and your roles.
   It gives you the threads, replies, likes, readings, watches and conversations that the checks call "yours".
   `TESTER` defaults to `iHiD`.

4. Start the site with `bin/dev`, which runs Sidekiq too, and sign in as yourself at http://local.exercism.io:3020/users/sign_in.
   iHiD is `ihid@exercism.org` with `password`.
5. Many checks change the state they check (approving, deleting, disabling, reading).
   Run the seed command again before you repeat one, or after any check that says "Reseed afterwards".
   Seeding takes about 20 seconds.

### Setting your state for a check

Each check starts with a command that sets your roles and moderation state, such as:

```
bin/forum-check-state <you> moderator
```

It writes straight to Postgres, so it takes under a second, and a reload of the page shows the new state.
It uses `DATABASE_URL` if that is set, and `exercism_pg_development` otherwise.
No cache needs clearing, because the site reads these columns on every request.

| State              | What you are                                                                            |
| ------------------ | --------------------------------------------------------------------------------------- |
| `member`           | A trusted member with no roles. You can flag posts.                                     |
| `new-member`       | An untrusted member with no roles. You can't flag posts.                                |
| `maturing`         | An Insider with no roles, so your posts show while Jev checks them.                     |
| `purgatory`        | An untrusted member in purgatory.                                                       |
| `moderator`        | The `moderator` role only. You see Bootcamp and Moderators, and not Maintainer admins.  |
| `maintainer`       | The `maintainer` role only. You see neither staff area.                                 |
| `maintainer-admin` | The `maintainer_admin` role. You see Maintainer admins, and not Moderators or Bootcamp. |
| `bootcamper`       | A trusted member who attends the bootcamp.                                              |
| `admin`            | The `admin`, `maintainer` and `supermentor` roles, as iHiD has in development.          |

iHiD's account is never moderated, so it always counts as trusted, and the `new-member`, `maturing` and `purgatory` states make no difference to it.
The command warns when that happens.
Anyone else counts as at least maturing once they have 10 reputation or 10 forum posts, whatever their state, and the command warns about that too.
At the end of a session, set yourself back with `bin/forum-check-state <you> admin` (iHiD) or `member`.

### Other people in the checks

The seeds also create these users, who write the posts you look at.
Each one's email is `<handle>@example.com` and their password is `password`.
A few steps need a second person, and say "in a private window, sign in as" one of them.

| Handle                       | What they are                                                         |
| ---------------------------- | --------------------------------------------------------------------- |
| `check-moderator`            | A moderator, who made some of the seeded moderation decisions.        |
| `check-reporter`             | Trusted. Made most of the seeded reports.                             |
| `check-waiting-for-jev`      | Untrusted. Their posts are waiting for Jev, so others don't see them. |
| `check-maturing-author`      | An Insider, so maturing. Their posts show while Jev checks them.      |
| `check-flagged-author`       | Maturing. Someone flagged several of their replies.                   |
| `check-flagged-opener`       | Maturing. Someone flagged the opening posts of their two threads.     |
| `check-author-to-disable`    | Maturing, with a flagged reply. For trying Disable user.              |
| `check-trusted-author`       | Trusted. You reported their reply.                                    |
| `check-approved-author`      | Maturing. A moderator approved their flagged reply.                   |
| `check-rejected-author`      | Maturing. A moderator rejected their flagged reply.                   |
| `check-purgatory-author`     | In purgatory, with two threads and a reply in bob's thread.           |
| `check-purgatory-to-approve` | In purgatory. For trying Approve on an author in purgatory.           |
| `check-disabled-author`      | Disabled by a moderator, with two threads and a reply. Can't sign in. |
| `check-pm-read-sender`       | A maintainer in a conversation with you that you've read.             |
| `check-pm-admin`             | An admin, who started a conversation with you.                        |

The sample threads' authors (`alice`, `bob`, `dem4ron`, `erikSchierboom`) write the ordinary posts.

### The full local import database (optional)

Some checks need real data and volume: long threads, real avatars and flair, imported posts, and how fast pages load.
For those, use the local copy of the forum import, `exercism_pg_forum_import`, in place of the seeded development database.
It holds real people's posts, so nothing from it goes into commits, issues or screenshots shared outside the team.

1. Stop any `bin/dev` that is running, because only one site should run at a time.
2. After each pull, migrate it: `DATABASE_URL=postgres://exercism:exercism@localhost:5432/exercism_pg_forum_import bin/rails db:migrate`.
3. Start the site on it: `DATABASE_URL=postgres://exercism:exercism@localhost:5432/exercism_pg_forum_import bin/dev`.
   `bin/dev` starts Sidekiq with the same `DATABASE_URL`, so background jobs write to the same database.
4. Sign in as iHiD (`ihid@exercism.org` / `password`), or as any imported user with `<handle lowercased>@example.com` / `password`.
   `bin/forum-check-state` works on it too, with the same `DATABASE_URL` set.
5. Both databases share one Redis.
   Before you switch, let Sidekiq finish its queue (http://local.exercism.io:3020/sidekiq, as an admin), or a job queued for one database will run against the other.
   Cached forum counts last a minute, so wait a minute or run `bin/rails runner 'Rails.cache.clear'` after switching.
6. To switch back, stop `bin/dev` and start it again without `DATABASE_URL`.

Don't run the seeds against the import database, because the forum seed deletes every forum row.

## Reading posts

1. **Markdown formatting.**
   State: `bin/forum-check-state <you> member`.
   Open `/forum/t/check-markdown-formatting/900001`.
   The heading, bold, italic, inline code, link, nested list, numbered list, blockquote, table, emoji and footnote should all be styled.
   The footnote's number is small and raised, and the notes sit under a line at the bottom of the post, in smaller grey text.
   Clicking the footnote's number highlights its note, and the ↩ highlights the number.
   If the target is already on screen, the page doesn't move.
   Otherwise the page scrolls just far enough to show it, not hidden under the site header or the reply dock.
   The ↩ is a plain arrow, not a large emoji.
   bob's reply has its own footnote, and its number jumps to bob's note, not the opening post's.
   The meetup time should show in your own time zone and language, not "15:00 UTC".

2. **HTML in a post.**
   State: `bin/forum-check-state <you> member`.
   On `/forum/t/check-markdown-formatting/900001`, look at bob's reply.
   The video and audio are gone.
   The link written as HTML has no button style and no red colour, and in the browser's inspector it has `rel="nofollow"`.

3. **Code blocks.**
   State: `bin/forum-check-state <you> member`.
   Open `/forum/t/check-code-blocks/900002`.
   Each block has a bar with its language and a Copy button that copies the code.
   The plain block's bar has only the Copy button, with no "Plain" or other label.
   The colours should be the forum's own.
   The long bash line should scroll inside its block on a phone, without the page scrolling sideways.
   dem4ron's block of 120 lines stops at 70% of the window's height and scrolls up and down inside itself, with its bar and Copy button staying at the top.
   The short blocks keep their natural height.

4. **Spoilers.**
   State: `bin/forum-check-state <you> member`.
   Open `/forum/t/check-spoilers/900003`.
   Both spoilers in the opening post start closed with their summaries, and open on click.
   The second has a highlighted code block inside.
   The reply's spoiler has no summary of its own and still opens.

5. **Math.**
   State: `bin/forum-check-state <you> member`.
   Open `/forum/t/check-math/900004`.
   The inline formula sits in the line of text.
   The quadratic formula is centred on its own line.
   The broken `\frac{a` shows its TeX with KaTeX's message after it.
   The math in inline code shows as written.
   On a phone, the wide equation scrolls sideways on its own.
   Check it in the light, sepia and dark themes.

6. **Math limits.**
   State: `bin/forum-check-state <you> member`.
   On `/forum/t/check-math/900004`, look at bob's reply.
   The first 20 expressions draw, and the 21st shows as `x_{21}` in inline code, with no `[math]`.
   The expression over 500 characters and the one with `\def` show as their TeX in inline code, and the long one wraps inside the post.

7. **Images.**
   State: `bin/forum-check-state <you> member`.
   Open `/forum/t/check-images/900005`.
   The world map shows as an image.
   The cat from another site shows as a link, not an image, because development never copies it.

8. **Mentions and quotes.**
   State: `bin/forum-check-state <you> member`.
   Open `/forum/t/check-mentions-and-quotes/900006`.
   The mention of you and `@bob` are links to your profiles, and `@someone-who-does-not-exist` is plain text.
   Post 3 shows the quote as one block with alice's avatar and name, and clicking it scrolls to the opening post and outlines it.
   Post 4 has a small "In response to bob" link beside its time, and clicking it scrolls to post 2.
   On a phone, post 4's header (name, reputation and time) stays on one line beside the avatar.

9. **Pagination.**
   State: `bin/forum-check-state <you> member`.
   Open `/forum/t/check-long-thread-that-paginates/900007`.
   It shows posts 1 to 20 with links to pages 2 and 3.
   Then open `/forum/t/check-long-thread-that-paginates/900007/35`: page 2 opens and scrolls to post 35, which is outlined for a moment.
   `/forum/t/check-long-thread-that-paginates/900007/999` shows page 3.
   The glance box's timeline doesn't say how many people wrote the replies in between, because the posts are on several pages.
   On a phone, open `/forum/t/check-long-thread-that-paginates/900007?page=3`: there is no "Thread at a glance" and no box of counts, the pager is centred under the last post, and "Reply to this thread" is a full-width button under the pager.

10. **Edit history.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum/t/check-edited-posts/900008`.
    The opening post and alice's reply both say "Edited".
    Click "Edited" on the opening post: the modal steps through three versions with the old and new side by side (one above the other on a phone).
    On alice's reply, the edit should name `check-moderator` as the editor.

11. **Likes.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum/t/check-likes/900009`.
    The opening post has 5 likes and bob's reply 2, with your heart filled in on both.
    alice's reply has none.
    In each post's actions, the heart comes before Copy link.
    Like and unlike alice's reply, and the count and the thread's total in the glance box should follow without a reload.

12. **Signed out on a thread.**
    In a private window, signed out, open `/forum/t/check-likes/900009`.
    The opening post and bob's reply show the heart with its count as plain text, with no hover or click, and alice's reply shows no heart.
    No post has Flag or Reply, and selecting text shows no Quote.
    "Reply to this thread" at the bottom takes you to sign in, and then to the reply page.
    On `/forum/t/check-locked-thread/900013`, there is no "Reply to this thread".

## Thread states

13. **Resolved by its author.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum/t/check-resolved-by-its-author/900010`, which is your thread.
    alice's reply has a green border and "Marked as the resolution".
    Under the opening post, the resolution box says "Resolved by alice", "Jump to post" on the right, and starts with "Use tally on the words", with no code and no spoiler text.
    Its arrow goes to the resolution.
    As the author you can unmark it, and the thread shows as unresolved without a reload.
    Reseed afterwards.

14. **Resolution on page 2.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum/t/check-resolved-by-a-moderator-resolution-on-page-2/900011`.
    Page 1's resolution box says "Resolved by check-moderator" for who marked it and quotes post 24.
    Its arrow loads page 2 and scrolls to post 24.

15. **Pinned thread.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum/programming`.
    "Check: Pinned thread" is first, with a pin before its title.
    On `/forum` (All threads) it sits where its last activity puts it, still with its pin.

16. **Locked thread, as a member.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum/t/check-locked-thread/900013`.
    Below the last post is a bar that says "This thread is locked", with no "Reply to this thread", and no post has Reply.
    Select some text: the toolbar has Copy Quote and Share and no Quote.
    The glance box and the thread's row on `/forum/programming` say Locked.
    `/forum/t/check-locked-thread/900013/reply` sends you back to the thread.
    Searching `status:locked` finds it.

17. **Locked thread, as a moderator.**
    State: `bin/forum-check-state <you> moderator`.
    Open `/forum/t/check-locked-thread/900013`.
    The bar says "This thread is locked. Only moderators can reply to it.", and "Reply to this thread", Reply and Quote all work.

18. **Thread about an exercise.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum/t/check-thread-about-an-exercise/900014`.
    The breadcrumbs end "Programming › Ruby › Two Fer", each a link to its list.
    The glance box links to the exercise with its icon.

19. **Announcement.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum/t/check-announcement/900015`.
    You can reply.
    Open New thread from `/forum/announcements-and-behind-the-scenes`: the composer doesn't offer Announcements.

## Reading, watching and your own threads

The seed marks every thread as read by you, apart from three.

20. **Unread posts.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum?filter=unread`.
    It lists only "Check: Unread posts", marked "3 unread posts", because only a thread you watch can be unread.
    Click it: the thread opens at post 4.
    Scroll to the end, go back to the list, and it has gone from Unread.
    Open `/forum/programming` and find "Check: Newer posts in a thread you don't watch".
    It has no unread marker and isn't in Unread, though it has posts you haven't read.
    Click it: the thread opens at post 3, where you left off.

21. **New thread.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum?filter=new`.
    It lists only "Check: New thread you haven't opened", marked New.
    The Off-topic card's count includes it.
    Open it, and it leaves New.

22. **Thread you watch.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum/t/check-thread-you-watch/900018`.
    The eye button after the title is on and the watching number counts you.
    It is in `/forum?mine=watching`.
    Turn it off and on.
    The number follows, toasts say "No longer watching" and "Watching thread", and the number stays right after a reload.

23. **Thread you muted.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum/t/check-thread-you-muted/900019`.
    The eye button is off, though you replied.
    It isn't in `/forum?mine=watching` but is in `/forum?mine=involved`.
    Reply, and the button stays off after a reload.

24. **Category you watch.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum/support`.
    The eye button after the title is on.
    Choose Account from the area dropdown (`/forum/support/account`): its button is on and locked, with the tooltip "You're watching all of “Bugs, problems and questions”".
    On `/forum` there is no button.

25. **Filter counts.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum/programming` and open the Filter dropdown.
    Each choice shows a number after a moment.
    Tick "Started by me" and the list's length matches the number it showed.
    In a private window, signed out, the choices have no numbers.

## Deleting

Deleting removes a post or thread for good, for everyone, moderators included, and each delete asks first in a dialog.

26. **Your thread with no replies.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum/t/check-your-thread-with-no-replies/900020`: the timeline in "Thread at a glance" says only that you started it, with no "replied" line.
    Click Delete on the opening post.
    A dialog asks "Delete this thread?" and says it can't be undone.
    Cancel, and nothing changes.
    Confirm: you land on `/forum/support/questions` with a "Thread deleted." toast, and the thread isn't listed.
    Its URL is now a 404, and stays one after `bin/forum-check-state <you> moderator`.
    Reseed afterwards.

27. **Your thread with replies.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum/t/check-your-thread-with-replies/900021` and click Delete on the opening post.
    bob has replied, so the dialog says "Delete this post?", that the thread and its replies will stay, and that your post will say "This post has been deleted".
    Confirm: a "Post deleted." toast shows, and the opening post becomes "This post has been deleted" with bob's reply still below it.
    It looks the same signed out in a private window, and after `bin/forum-check-state <you> moderator`.
    Reseed afterwards.

28. **A moderator deleting someone's opening post.**
    State: `bin/forum-check-state <you> moderator`.
    Open `/forum/t/check-thread-about-an-exercise/900014` and click Delete on alice's opening post.
    bob has replied, so the dialog says "Delete this post?", that the thread and its replies will stay, and its button says "Delete post".
    Confirm: a "Post deleted." toast shows, and the opening post becomes "This post has been deleted" with bob's reply still below it.
    Reseed afterwards.

29. **Deleted replies.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum/t/check-deleted-replies/900022`.
    Posts 2 and 4 are gone, with no placeholder, so the numbers go 1, 3, 5, 6, 7.
    Post 7 says it replies to post 3.
    `/forum/t/check-deleted-replies/900022/2` opens the thread and scrolls to post 3.
    Now delete your own reply (post 5): the dialog says "This will remove the post from the thread. It cannot be undone."
    Confirm: the reply leaves the page, a "Post deleted." toast shows, and post 6 no longer says it replies to anyone.
    Reload: it is still gone, and the reply count in the glance box went down.
    Reply: your new post is number 8, never 5 or 7.
    Without a reload, the timeline in "Thread at a glance" ends with you replying just now.
    On `/forum/programming`, the thread is at the top, with you as the last poster.
    Both show at once, before any background job runs.
    After `bin/forum-check-state <you> moderator`, you see exactly the same posts.
    Reseed afterwards.

30. **Delete thread from the moderators' box.**
    State: `bin/forum-check-state <you> moderator`.
    Open `/forum/t/check-thread-for-a-moderator-to-delete/900023` and click Delete thread at the bottom of the Moderator Controls box.
    The dialog says the whole thread will be deleted with all its replies.
    Cancel, and nothing changes.
    Confirm: you land on `/forum/programming` with "Thread deleted.", and the thread's URL is a 404, for you too.
    Reseed afterwards.

31. **Opening post deleted by its author.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum/t/check-opening-post-deleted-by-its-author/900047`, your thread whose opening post you deleted.
    You see "This post has been deleted" in place of the opening post, with no Edit, Like, Quote, Reply or Flag on it, and bob's reply and your own as normal.
    It looks the same signed out in a private window.
    The thread's row on `/forum/support/questions` says 2 replies.
    Then run `bin/forum-check-state <you> moderator` and delete bob's reply: only your own reply is left, so the whole thread goes, and you land on the category with "Thread deleted.".
    Reseed afterwards.

## Moving posts

32. **Posts moved out.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum/t/check-posts-moved-out-of-this-thread/900024`.
    It has posts 1, 2 and 5, with a gap where 3 and 4 were.
    Its row on `/forum/programming` says 2 replies, with bob as the last poster.
    `/forum/t/check-posts-moved-out-of-this-thread/900024/3` opens this page.

33. **Posts moved in.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum/t/check-posts-moved-into-a-new-thread/900025` in Off-topic.
    dem4ron's post is the opening post and dem4ron is the thread's author.
    It kept its like and its edit history.

34. **Moving posts yourself.**
    State: `bin/forum-check-state <you> moderator`.
    Open `/forum/t/check-move-posts-yourself/900026` and click Move posts in the Moderator Controls box.
    The opening post says it can't move, and the flagged reply (4) has no checkbox.
    There is no post 3, because it was deleted.
    Choose posts 2 and 6 and the resolution (5, with a like and an edit), and move them to an existing thread, such as "Check: Likes".
    The browser opens that thread at the moved posts, which kept their like and edit history.
    Back in this thread, it shows as unresolved.
    Reseed afterwards.

35. **The moderators' box.**
    State: `bin/forum-check-state <you> moderator`.
    Open `/forum/t/check-moderator-switches-and-dropdowns/900027`.
    The Moderator Controls box has Category, Track (Ruby, shown straight away) and Exercise (Two Fer), and the Locked and Pinned switches.
    Move posts has no hint text under it.
    Flip each switch: only that control waits, nothing else greys out, and the thread's tags change.
    Change the track: the exercise clears.
    Move the thread to Off-topic: the Track and Exercise dropdowns go, and "Thread at a glance" still shows the exercise.
    Reseed afterwards.

## Who can see what

36. **Bootcamp.**
    State: `bin/forum-check-state <you> bootcamper`.
    `/forum/t/check-bootcamp-thread/900028` opens.
    On `/forum` you see it in All threads with a Bootcamp label, and there is a Bootcamp card.
    It opens with `bin/forum-check-state <you> moderator` too.
    With `bin/forum-check-state <you> member`, it is a 404, there is no Bootcamp card, and searching "Bootcamp thread" finds nothing.
    Signed out in a private window, it is a 404.

37. **Moderators' area.**
    State: `bin/forum-check-state <you> moderator`.
    `/forum/t/check-moderators-thread/900029` opens, and on `/forum/building-exercism` the area dropdown has Moderators and not Maintainer admins.
    It opens with `admin` too.
    With `maintainer-admin`, `maintainer` and `member`, it is a 404.

38. **Maintainer admins' area.**
    State: `bin/forum-check-state <you> maintainer-admin`.
    `/forum/t/check-maintainer-admins-thread/900030` opens.
    With `moderator`, `maintainer` and `member`, it is a 404.
    With `maintainer`, Building Exercism offers neither area.
    With `admin`, Building Exercism offers both areas, and All threads lists both threads.

## Flagging

39. **Flag buttons.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum/t/check-flag-someone-s-post/900031`.
    alice's post and the maturing author's reply have a Flag button, and your own reply doesn't.
    With `bin/forum-check-state <you> new-member`, no post has one (this doesn't apply to iHiD's account).

40. **Flagging a post.**
    State: `bin/forum-check-state <you> member`.
    On `/forum/t/check-flag-someone-s-post/900031`, flag the maturing author's reply.
    "Something else" needs more text before Flag post works.
    Send it: the reply becomes "Post hidden. This post has been hidden while it gets checked by moderators."
    It stays hidden after a reload, and signed out in a private window.
    Reseed afterwards.

## Moderation states

41. **Thread waiting for Jev.**
    State: `bin/forum-check-state <you> member`.
    `/forum/t/check-thread-waiting-for-jev/900032` is a 404, and the thread isn't in All threads, Programming's count or search.
    With `bin/forum-check-state <you> moderator`, it opens with "This post is being checked by our moderation systems", in an amber band with Approve, Delete and Disable user, and the post has a dashed amber border.
    In a private window, sign in as `check-waiting-for-jev`: it opens with the same note and border but no buttons, with no Like heart, Reply or Flag.
    The timeline in "Thread at a glance" starts with "Thread started", and names nobody.
    As the moderator, click Approve: the band goes, and with `bin/forum-check-state <you> member` the thread is in All threads and opens as normal.
    Reseed afterwards.

42. **Replies waiting for Jev.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum/t/check-replies-waiting-for-jev/900033`.
    You see the opening post and the maturing author's reply (3), and the untrusted author's reply (2) is missing.
    The thread's row on `/forum/programming` says 1 reply, with the maturing author as the last poster, and the thread isn't unread.
    The row's People column has no avatar for `check-waiting-for-jev`.
    With `bin/forum-check-state <you> moderator`, both replies show.
    In a private window, as `check-waiting-for-jev`, reply 2 shows with "This post is being checked by our moderation systems" and a dashed amber border, with no buttons in the band.
    As the moderator, reply 2 has Approve, Delete and Disable user in its band.
    Click Delete: a modal asks first, and once you confirm, reply 2 is gone.
    Reseed afterwards.

43. **Flagged reply, approve.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum/t/check-flagged-reply-to-approve/900034`.
    Reply 2 is "Post hidden. This post has been hidden while it gets checked by moderators."
    In a private window, as `check-flagged-author`, it shows with "This post has been flagged. Our moderators will check it shortly. It is hidden until then." and no Edit.
    Run `bin/forum-check-state <you> moderator` and reload: it shows with "This post needs checking" and Approve, Delete and Disable user, and the Moderator Controls box says "1 post has been flagged".
    Click Approve: the band goes and so does the box's count.
    With `bin/forum-check-state <you> member`, the reply shows as normal.
    Reseed afterwards.

44. **Flagged reply, delete.**
    State: `bin/forum-check-state <you> moderator`.
    Open `/forum/t/check-flagged-reply-to-delete/900035` and click Delete on reply 2's band.
    A dialog asks first.
    Cancel, and nothing changes.
    Click it again and confirm: the reply leaves the page with a "Post deleted." toast, and it has gone from `/moderation/review/posts`.
    Reseed afterwards.

45. **Flagged reply, disable its author.**
    State: `bin/forum-check-state <you> moderator`.
    Open `/forum/t/check-flagged-reply-whose-author-to-disable/900036` and click Disable user on reply 2.
    A dialog names `check-author-to-disable`.
    Cancel, and nothing changes.
    Confirm: they are listed as disabled on `/moderation/users`.
    Reply 2 has gone from the thread, because disabling a user from a post rejects the post.
    With `bin/forum-check-state <you> member`, the reply doesn't show at all.
    Back as `moderator`, enable them again on `/moderation/users`, and the reply stays gone.
    Reseed afterwards.

46. **Flagged opening post.**
    State: `bin/forum-check-state <you> member`.
    Nobody else has replied, so "Check: Flagged opening post" isn't in your lists or search, and `/forum/t/check-flagged-opening-post/900037` is a 404, signed out too.
    With `bin/forum-check-state <you> moderator`, it opens, and the opening post has "This post needs checking" and the three buttons.
    Click Delete: the dialog says "Delete this post?" and that the thread will be deleted with it.
    Confirm, and you land on the category with "Thread deleted.".
    Reseed afterwards.

47. **Flagged opening post with a reply.**
    State: `bin/forum-check-state <you> member`.
    bob has replied, so "Check: Flagged opening post with a reply" is listed, with no author in its row.
    Open `/forum/t/check-flagged-opening-post-with-a-reply/900048`: the opening post is "Post hidden" and bob's reply shows as normal.
    Signed out in a private window, search for "Flagged opening post with a reply" at `/forum/search`: the result shows the title with no excerpt.
    With `bin/forum-check-state <you> moderator`, the same search shows the excerpt.
    Still as a moderator, click Delete on the opening post's "This post needs checking" band: the dialog says the thread and its replies will stay, and confirming keeps the thread with "This post has been deleted" in the opening post's place.
    Reseed, then in a private window sign in as `check-flagged-opener` and delete your opening post: the dialog says the thread and its replies will stay, and the thread stays listed with the placeholder.
    Reseed afterwards.

48. **Reported post by a trusted author.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum/t/check-reported-post-by-a-trusted-author/900038`.
    The reply shows as normal, with your Flag button red, because you reported it.
    Signed out it shows as normal too.
    With `bin/forum-check-state <you> moderator`, it has "This post needs checking" and the three buttons, and you can still like, quote, reply to it and mark it as the resolution.
    Click Approve: the band goes, and it leaves `/moderation/review/posts`.
    Reseed afterwards.

49. **Approved post.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum/t/check-approved-post/900039`.
    The reply shows as normal with your Flag button red.
    With `bin/forum-check-state <you> moderator`, it has no band.

50. **Rejected post.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum/t/check-rejected-post/900040`.
    A moderator rejected reply 2, which deleted it, so you see only the opening post, and the same with `moderator`.
    The thread's row on `/forum/programming` says 0 replies, with bob as the last poster.

51. **Thread by an author in purgatory.**
    State: `bin/forum-check-state <you> member`.
    bob has replied, so you find "Check: Thread by an author in purgatory" on `/forum/programming`, with no author in its row.
    Open `/forum/t/check-thread-by-an-author-in-purgatory/900041`: the opening post and post 3 are "Post hidden", and bob's reply shows.
    With `bin/forum-check-state <you> moderator`, both have "This post needs checking" and the three buttons, and the Moderator Controls box says "2 posts have been flagged".
    In a private window, as `check-purgatory-author`, both posts show with "This post has been flagged. Our moderators will check it shortly. It is hidden until then."

52. **Thread by an author in purgatory with no replies.**
    State: `bin/forum-check-state <you> member`.
    `/forum/t/check-thread-by-an-author-in-purgatory-with-no-replies/900042` is a 404, and isn't in your lists, signed out too.
    With `bin/forum-check-state <you> moderator`, it isn't in your lists or search either, and it still opens from its link.

53. **Reply by an author in purgatory.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum/t/check-reply-by-an-author-in-purgatory/900043`.
    Reply 2 is "Post hidden" and alice's reply 3 shows.
    Run `bin/forum-check-state <you> moderator` and click Delete on reply 2.
    A dialog asks first.
    Confirm: the reply leaves the page, and `check-purgatory-author` is still listed on `/moderation/review/users`.
    Reseed afterwards.

54. **Approving an author in purgatory.**
    State: `bin/forum-check-state <you> moderator`.
    Open `/forum/t/check-author-in-purgatory-to-approve/900044` and click Approve on the opening post.
    A dialog (not a browser prompt) names `check-purgatory-to-approve`.
    Confirm: the author has gone from `/moderation/review/users`.
    With `bin/forum-check-state <you> member`, you see the opening post.
    Reseed afterwards.

55. **Thread by a disabled author.**
    State: `bin/forum-check-state <you> member`.
    bob has replied, so `/forum/t/check-thread-by-a-disabled-author/900045` opens and is in your lists, signed out too.
    The opening post says "This post has been deleted" and bob's reply shows as normal.
    With `bin/forum-check-state <you> moderator`, the opening post shows with "Its author is disabled, so others see this post as deleted."

56. **Thread by a disabled author with no replies.**
    State: `bin/forum-check-state <you> member`.
    `/forum/t/check-thread-by-a-disabled-author-with-no-replies/900049` is a 404, and isn't in your lists or search, signed out too.
    With `bin/forum-check-state <you> moderator`, it isn't in your lists or search either, and it still opens from its link.

57. **Reply by a disabled author.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum/t/check-reply-by-a-disabled-author/900046`.
    Reply 2 doesn't show at all, and alice's reply 3 does.
    The thread's row on `/forum/programming` says 1 reply, with alice as the last poster, and the thread isn't unread.
    With `bin/forum-check-state <you> moderator`, reply 2 doesn't show either.
    Signing in as `check-disabled-author` in a private window fails.

58. **Your own posts in purgatory.**
    State: `bin/forum-check-state <you> purgatory` (this doesn't apply to iHiD's account).
    Open `/forum/t/check-resolved-by-its-author/900010`, your thread.
    Your opening post shows with "This post has been flagged. Our moderators will check it shortly. It is hidden until then.", with no buttons.
    Set yourself back with `bin/forum-check-state <you> member` before the next check.

59. **The moderation pages.**
    State: `bin/forum-check-state <you> moderator`.
    Open `/moderation/review/posts`.
    It lists the open items as "Forum post", each with its thread's title, the text, the reason, who flagged it and a link that opens the post in its thread: the flagged replies in 900026, 900034, 900035 and 900036, the flagged opening posts in 900037 and 900048, and the reported reply in 900038.
    Press Reject Post on one: a dialog says what rejecting will do (the reply is deleted; for the opening post in 900037 the whole thread is deleted, and for the one in 900048 the replies stay).
    `/moderation/review/users` lists `check-purgatory-author` and `check-purgatory-to-approve`.
    `/moderation/users` lists `check-disabled-author` as disabled.
    Permanently Approve User, Disable User, Disable, Enable and Remove (on Blocked domains) each ask in a dialog, not a browser prompt.
    Reseed afterwards.

## Writing

60. **The composer's preview.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum/t/check-likes/900009` and click Reply to this thread.
    Type `@bob`, `[math]\frac{1}{2}[/math]`, a code block and a heading.
    About half a second after you stop typing, the preview shows the mention as a link and draws the rest as the published post will, with no blank or flash while you type.
    Write 21 expressions such as `[math]x_1[/math]` in a row: the preview draws the first 20 and shows the 21st as inline code.
    Press Cancel, which keeps the draft.

61. **Dates and images in the composer.**
    State: `bin/forum-check-state <you> member`.
    In the reply on `/forum/t/check-likes/900009`, open the Date button's picker and press Insert: the date goes into the text and the reply stays unposted.
    Upload a text file renamed to `notes.png`: the composer says it must be a PNG, JPEG, GIF, WebP or SVG image.
    Upload a real PNG: it shows in the preview.
    Press Cancel.

62. **Discarding an edit.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum/t/check-flag-someone-s-post/900031` and click Edit on your own reply.
    Change the text and press Cancel: a dialog (not a browser prompt) asks before it discards your changes.

63. **Odd URLs.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum?page=99999999999999999999`, `/forum?page[a]=1`, `/forum/t/check-likes/900009/99999999999999999999` and `/forum/search?q[a]=1`.
    Each shows a page, not an error.

## Layout and languages

64. **Phones.**
    State: `bin/forum-check-state <you> member`.
    At phone width, open `/forum`, `/forum/programming`, `/forum/t/check-code-blocks/900002` and `/forum/search?q=check`.
    The thread list's rows, the "Categories and filters" button, the thread page and the search fit with nothing scrolling sideways.
    Each thread row shows only its title and tags, with no "Started by", counts or time.

65. **German.**
    This needs the translations: `git clone --depth 1 --single-branch https://github.com/exercism/i18n.git /opt/exercism/efs/repos/i18n`.
    Signed out in a private window, open `/de/forum`.
    The heading, tabs, filter menu, category cards and empty states are in German, and the posts and thread titles stay as written.
    Click a category, a thread and the search: every link keeps `/de`.
    Strings that haven't been translated yet show in English, never as a raw key.

66. **Moderation pages in German.**
    State: `bin/forum-check-state <you> moderator`.
    Set your language to German in your settings, then open `/moderation/review/posts`, `/moderation/review/users`, `/moderation/users` and `/moderation/blocked_domains`.
    Nothing shows a raw key, such as `rejectConsequence.hidden`.
    Set your language back afterwards.

## Private messages

Your Messages count in the profile menu includes any other unread conversations you have, so the numbers below are what the seeded conversations add.

67. **Unread conversation.**
    State: `bin/forum-check-state <you> maintainer`.
    Open the profile menu: Messages counts 3 from the seeds (900001, 900004 and 900007), and its tooltip says "Unread conversations".
    Open `/messages`: the conversation with `check-pm-unread-sender` shows 3 unread.
    Open `/messages/900001`: it opens on the "New messages" marker above the last three messages.
    Wait two seconds with them on screen, and the menu count drops by one without a reload.

68. **Read conversation.**
    State: `bin/forum-check-state <you> maintainer`.
    `/messages/900002` (with `check-pm-read-sender`) shows no unread count in the list and no "New messages" marker.

69. **Muted conversation.**
    State: `bin/forum-check-state <you> maintainer`.
    In `/messages`, the conversation with `check-pm-muted-sender` shows a grey message count, not an unread count, and doesn't count in the menu.
    Open `/messages/900003` and unmute it: the menu count goes up by one.
    Mute it again.

70. **Long conversation.**
    State: `bin/forum-check-state <you> maintainer`.
    Open `/messages/900004` (60 messages with `check-pm-long-sender`).
    It opens on the "New messages" marker after message 30, and the header counts all 60.
    Scroll up: messages 1 to 10 load under a spinner, and the message you were reading stays in place.
    Jump to top goes to message 1.
    Scroll to the bottom and wait two seconds: the conversation's unread count goes.
    Reseed afterwards.

71. **Group conversation.**
    State: `bin/forum-check-state <you> maintainer`.
    Open `/messages/900005`.
    The header and the list name all three other people, each message shows its author, and the title names them.

72. **Message content and your own messages.**
    State: `bin/forum-check-state <you> maintainer`.
    Open `/messages/900006`.
    The first message shows bold, a link, a list and a highlighted code block, and the second shows the map image.
    The third says "Edited".
    The sixth draws its math with KaTeX, shows the cat as a link, and its HTML link has no button style or colour.
    The last has a code block of 120 lines that stops at 70% of the window's height and scrolls inside itself.
    Your own two messages have Edit and Delete, and the others' don't.
    Edit one.
    Delete the other: it asks in a dialog, not a browser prompt.
    Reseed afterwards.

73. **A conversation you already have.**
    State: `bin/forum-check-state <you> maintainer`.
    In `/messages`, click New conversation and choose `check-pm-read-sender`.
    Half a second later a notice says you already have a conversation with them, with a link that opens `/messages/900002`.
    Add `check-pm-group-a` and the notice goes.
    Type `[math]\frac{1}{2}[/math]` and `@bob` in the message: the preview draws the math, and `@bob` stays plain text.

74. **As a student.**
    State: `bin/forum-check-state <you> member`.
    Open `/messages`.
    There is no New conversation button (this doesn't apply to iHiD's account, because admins can message anyone).
    `/messages/900007` (from `check-pm-admin`) has one unread message, and you can reply.
    `/messages/900008`, between two other people, is a 404.

75. **Live messages.**
    State: `bin/forum-check-state <you> maintainer`.
    Open `/messages/900002`, and in a private window sign in as `check-pm-read-sender` and open it too.
    A message sent in one window appears in the other within a second or two, with no reload.
    Edit and delete it, and the other window follows.
    Scroll up in one window while the other sends: it stays where it is and Jump to latest shows.
    With `/messages/900005` open in the private window, a message in 900002 only moves 900002 to the top of its list with an unread count.

76. **Message emails.**
    State: `bin/forum-check-state <you> maintainer`.
    Send a message in `/messages/900002`.
    Run `bin/forum-check-state <you> admin` and open http://local.exercism.io:3020/sidekiq/scheduled: the email job for `check-pm-read-sender` waits ten minutes.
    If `check-pm-read-sender` reads the message in a private window within those ten minutes, no email goes when the job runs.

## Areas and languages

77. **Tracks only in Exercises & Content.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum/support`: the card has the area dropdown and no track dropdown.
    Choose Exercises & Content in the area dropdown: a track dropdown appears, and the address bar shows `/forum/support/exercises-and-content`.
    Choose Ruby: "Check: Exercise content problem" is listed.
    Choose Questions: the track dropdown goes, and so does `ruby` from the address bar.
    `/forum/support/content/ruby` redirects to `/forum/support/exercises-and-content/ruby`, and `/forum/support/ruby` is a 404.

78. **Languages in Translation.**
    State: `bin/forum-check-state <you> member`.
    Open `/forum/support/translation`: the card has a language dropdown in place of the track dropdown, starting with "Any language".
    Choose "português do Brasil (Brazilian Portuguese)": the address bar shows `/forum/support/translation/pt-BR`, and the heading ends with that name.
    "Check: Glossary pt-BR" is first because it is pinned, although "Check: Translation question pt-BR" is newer.
    "Check: Translation question de" isn't listed.
    Open the glossary thread: the breadcrumbs and "Thread at a glance" name the language, and each links back to the language's list.

79. **Starting a Translation thread.**
    State: `bin/forum-check-state <you> member`.
    On `/forum/support/translation/de`, click Start new thread.
    The Language dropdown says "Deutsch (German)", and there is no Track or Exercise dropdown.
    Change the category to Exercises & Content: the Language dropdown goes, and Track and Exercise appear.
    Change it back to Translation, post the thread, and check that it shows on `/forum/support/translation/de`.
    Reseed afterwards.

80. **Setting a thread's language as a moderator.**
    State: `bin/forum-check-state <you> moderator`.
    Open `/forum/t/check-translation-question-de/900052`.
    The Moderator Controls box has a Language dropdown and no Track or Exercise.
    Change the language to "français (French)": the breadcrumbs and "Thread at a glance" follow.
    Move the thread to Questions: the Language dropdown goes, and the thread has no language.
    Reseed afterwards.

81. **Searching by language.**
    State: `bin/forum-check-state <you> member`.
    Search for `locale:pt-BR` and press Enter.
    It becomes a bubble, and only the two pt-BR threads are found.

## With the full import database

These need the optional import database from the setup, signed in as iHiD.

82. **Real threads.**
    Open a long imported thread, such as http://local.exercism.io:3020/forum/t/107252.
    Its pages load quickly, its long code block stops at 70% of the window's height, and the avatars show.

83. **Flair and reputation.**
    Open an imported thread with posts by people with several flairs, one flair and none.
    Beside each author's name, the chip shows the reputation and one icon for each flair, and someone with no flairs gets just the reputation.
    Hover and tab to the reputation and each icon: each opens the same card as on a profile page.

84. **Thread lists at volume.**
    Open `/forum`, `/forum/programming` and `/forum?order=top`.
    Each loads quickly, the People column shows avatars, and the Unread and New counts in the tabs match what each tab lists.
    Open `/forum?filter=unread`: it lists only threads iHiD watches, and each one opens at a post he hasn't read.

## Emoji and track shortcodes

85. **Emoji and track icons in a reply.**
    State: `bin/forum-check-state <you> member`.
    Open any thread and click Reply.
    Type `:ro`: a menu of emoji opens under the `:`, with 🚀 `:rocket:` in it.
    Move with the arrow keys and press Enter: `:rocket: ` goes in, and the preview shows 🚀.
    Type `:lang-ru` and click Ruby's icon with the mouse: `:lang-ruby: ` goes in, and the preview shows Ruby's icon in the line of text.
    Type `` `:ro `` inside backticks: no menu opens.
    Post the reply: it shows 🚀 and Ruby's icon, and hovering the icon shows "Ruby".

86. **Shortcodes that stay as text.**
    In the same reply, write `Foo::x::Bar`, `:not_an_emoji:`, `:lang-nope:` and `` `:rocket:` ``.
    All four show exactly as written, the last one as code.

87. **A thread title with shortcodes.**
    Start a new thread titled `Shipping :rocket: with :lang-ruby:`.
    The thread's heading and its row in the list show 🚀 and Ruby's icon.
    The browser tab's title reads "Shipping 🚀 with | Exercism".

88. **Emoji in a private message.**
    Open New conversation at `/messages`, type `:+1` and choose 👍.
    The preview and the sent message show 👍.

## Link titles

89. **Links to Exercism pages.**
    State: `bin/forum-check-state <you> member`.
    Open any thread and click Reply.
    Type `See http://local.exercism.io:3020/tracks/ruby for more.` and, on a line of its own, `http://local.exercism.io:3020/tracks/ruby/exercises/bob`.
    Within a second the preview shows "Ruby on Exercism" inside the sentence and "Bob in Ruby on Exercism" on its own line, and both still go to those pages.
    Add `[my link](http://local.exercism.io:3020/tracks/ruby)`: it stays "my link".
    Add a link to your own profile: it shows "<your handle>'s profile on Exercism".
    Post the reply, and it shows the same titles.

90. **Links to other sites.**
    This needs Sidekiq, which `bin/dev` runs.
    State: `bin/forum-check-state <you> member`.
    Reply to any thread with `Read https://www.ruby-lang.org/en/ today.`
    The preview and the new post show the address at first.
    Reload the page a few seconds later: the link shows the page's title, and still goes to the same address.
    Reply again with a link to a PDF or an image: it keeps showing the address.

91. **Link titles in a private message.**
    Open New conversation at `/messages` and send a message with `http://local.exercism.io:3020/tracks/ruby` and `https://www.ruby-lang.org/en/` on their own lines.
    The preview shows "Ruby on Exercism" and the other address.
    Reload a few seconds after sending: the second link shows the Ruby site's title.
