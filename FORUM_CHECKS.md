# Forum checks

This is a list of things to check by hand in the forum and in private messages. Each entry is one thread or conversation that the development seeds create in the state it needs, so you can go to it, do one thing and see whether it looks right.

## Setting up

1. Reseed the development database. The forum seed deletes every forum row and starts afresh. The messages seed only replaces the conversations of its own `check-pm-` users.

   ```
   bin/rails forum:seed_dev messages:seed_dev
   ```

   Both need the users from `db:seed`. Run them again whenever you want to check something a second time, because many checks change the state they check (approving, deleting, disabling, reading).

2. Sign in at http://local.exercism.io:3020/users/sign_in. Every seeded user's email is `<handle>@example.com` and their password is `password`. iHiD is `ihid@exercism.org` with `password`, and is an admin. Use a private window to be a second user at the same time, or to be signed out.

3. Paths below are on http://local.exercism.io:3020. Every seeded thread's title starts "Check:" and has a fixed id from 900001, and so does every seeded conversation.

### Who's who

| Handle                       | What they are                                                                         |
| ---------------------------- | ------------------------------------------------------------------------------------- |
| `check-student`              | A student whose account a moderator approved, so they are trusted and can flag posts. |
| `check-new-student`          | A new account with no reputation or posts. Untrusted, so they can't flag.             |
| `check-moderator`            | The `moderator` role only. Sees Bootcamp and Moderators, not Maintainer admins.       |
| `check-maintainer`           | The `maintainer` role only. Sees neither staff area.                                  |
| `check-maintainer-admin`     | The `maintainer_admin` role. Sees Maintainer admins, not Moderators or Bootcamp.      |
| `check-bootcamper`           | A bootcamp attendee.                                                                  |
| `check-reporter`             | Trusted. Made most of the seeded reports.                                             |
| `check-waiting-for-jev`      | Untrusted. Their posts are waiting for Jev, so others don't see them.                 |
| `check-maturing-author`      | An Insider, so maturing. Their posts show while Jev checks them.                      |
| `check-flagged-author`       | Maturing. Someone flagged three of their replies.                                     |
| `check-flagged-opener`       | Maturing. Someone flagged their thread's opening post.                                |
| `check-author-to-disable`    | Maturing, with a flagged reply. For trying Disable user.                              |
| `check-trusted-author`       | Trusted. `check-student` reported their reply.                                        |
| `check-approved-author`      | Maturing. A moderator approved their flagged reply.                                   |
| `check-rejected-author`      | Maturing. A moderator rejected their flagged reply.                                   |
| `check-purgatory-author`     | In purgatory, with posts from before and a thread from after.                         |
| `check-purgatory-to-approve` | In purgatory. For trying Approve on an author in purgatory.                           |
| `check-disabled-author`      | Disabled by a moderator. Can't sign in.                                               |
| `check-pm-maintainer`        | A maintainer, so they can start conversations. Most messages checks are as them.      |
| `check-pm-student`           | A student, in one conversation that iHiD started.                                     |

The sample threads' authors (`alice`, `bob`, `dem4ron`, `erikSchierboom`) write the ordinary posts.

## Reading posts

1. **Markdown formatting.** As anyone, open `/forum/t/check-markdown-formatting/900001`. The heading, bold, italic, inline code, link, nested list, numbered list, blockquote, table, emoji and footnote should all be styled, and the footnote's number should jump to its note at the bottom and back. The meetup time should show in your own time zone and language, not "15:00 UTC".

2. **Code blocks.** Open `/forum/t/check-code-blocks/900002`. Each block has a bar with its language (none for the plain one) and a Copy button that copies the code. The colours should be the forum's own. The long bash line should scroll inside its block on a phone, without the page scrolling sideways.

3. **Spoilers.** Open `/forum/t/check-spoilers/900003`. Both spoilers in the opening post start closed with their summaries, and open on click. The second has a highlighted code block inside. The reply's spoiler has no summary of its own and still opens.

4. **Math.** Open `/forum/t/check-math/900004`. The inline formula sits in the line of text. The quadratic formula is centred on its own line. The broken `\frac{a` shows its TeX with KaTeX's message after it. The math in inline code shows as written. On a phone, the wide equation scrolls sideways on its own. Check it in the light, sepia and dark themes.

5. **Images.** Open `/forum/t/check-images/900005`. The world map shows as an image. The cat from another site shows as a link, not an image, because development never copies it.

6. **Mentions and quotes.** As `check-student`, open `/forum/t/check-mentions-and-quotes/900006`. `@check-student` and `@bob` are links to their profiles, and `@someone-who-does-not-exist` is plain text. Post 3 shows the quote as one block with alice's avatar and name, and clicking it scrolls to the opening post and outlines it. Post 4 says it replies to bob, and clicking that scrolls to post 2.

7. **Pagination.** Open `/forum/t/check-long-thread-that-paginates/900007`. It shows posts 1 to 20 with links to pages 2 and 3. Then open `/forum/t/check-long-thread-that-paginates/900007/35`: page 2 opens and scrolls to post 35, which is outlined for a moment. `/forum/t/check-long-thread-that-paginates/900007/999` shows page 3. The glance box's timeline doesn't say how many people wrote the replies in between, because the posts are on several pages.

8. **Edit history.** Open `/forum/t/check-edited-posts/900008`. The opening post and alice's reply both say "Edited". Click "Edited" on the opening post: the modal steps through three versions with the old and new side by side (one above the other on a phone). On alice's reply, the edit should name `check-moderator` as the editor.

9. **Likes.** As `check-student`, open `/forum/t/check-likes/900009`. The opening post has 5 likes and bob's reply 2, with your heart filled in on both. alice's reply has none. Like and unlike alice's reply, and the count and the thread's total in the glance box should follow without a reload. Signed out, pressing Like takes you to sign in and then back.

## Thread states

10. **Solved by its author.** As `check-student`, open `/forum/t/check-solved-by-its-author/900010`. alice's reply has a green border and "Marked as the answer". Under the opening post, the answer box says "Solved by alice", "Marked as solved by check-student" and starts with "Use tally on the words", with no code and no spoiler text. Its arrow goes to the answer. As the author you can unmark it, and the thread shows as unsolved without a reload. Reseed afterwards.

11. **Answer on page 2.** Open `/forum/t/check-solved-by-a-moderator-answer-on-page-2/900011`. Page 1's answer box says "Marked as solved by check-moderator" and quotes post 24. Its arrow loads page 2 and scrolls to post 24.

12. **Pinned thread.** Open `/forum/programming`. "Check: Pinned thread" is first, with a pin before its title. On `/forum` (All threads) it sits where its last activity puts it, still with its pin.

13. **Locked thread, as a student.** As `check-student`, open `/forum/t/check-locked-thread/900013`. Below the last post is a bar that says "This thread is locked", with no "Reply to this thread", and no post has Reply. Select some text: the toolbar has Copy Quote and Share and no Quote. The glance box and the thread's row on `/forum/programming` say Locked. `/forum/t/check-locked-thread/900013/reply` sends you back to the thread. Searching `status:locked` finds it.

14. **Locked thread, as a moderator.** As `check-moderator`, open `/forum/t/check-locked-thread/900013`. The bar says "This thread is locked. Only moderators can reply to it.", and "Reply to this thread", Reply and Quote all work.

15. **Thread about an exercise.** Open `/forum/t/check-thread-about-an-exercise/900014`. The breadcrumbs end "Programming › Ruby › Two Fer", each a link to its list. The glance box links to the exercise with its icon.

16. **Announcement.** As `check-student`, open `/forum/t/check-announcement/900015`. You can reply. Open New thread from `/forum/announcements-and-behind-the-scenes`: the composer doesn't offer Announcements.

## Reading, watching and your own threads

All of these are as `check-student`, who has read every thread apart from two.

17. **Unread posts.** Open `/forum?filter=unread`. It lists only "Check: Unread posts", marked "3 unread posts". Click it: the thread opens at post 4. Scroll to the end, go back to the list, and it has gone from Unread.

18. **New thread.** Open `/forum?filter=new`. It lists only "Check: New thread you haven't opened", marked New. The Off-topic card's count includes it. Open it, and it leaves New.

19. **Thread you watch.** Open `/forum/t/check-thread-you-watch/900018`. The eye button after the title is on and the watching number counts you. It is in `/forum?mine=watching`. Turn it off and on, and the number follows.

20. **Thread you muted.** Open `/forum/t/check-thread-you-muted/900019`. The eye button is off, though you replied. It isn't in `/forum?mine=watching` but is in `/forum?mine=involved`. Reply, and the button stays off after a reload.

21. **Category you watch.** Open `/forum/support`. The eye button after the title is on. Choose Account from the area dropdown (`/forum/support/account`): its button is on and locked, with the tooltip "You're watching every area of Bugs, problems and questions". On `/forum` there is no button.

22. **Your thread with no replies.** Open `/forum/t/check-your-thread-with-no-replies/900020`. The opening post has Delete. Delete it and confirm: you land on `/forum/support/questions` and the thread isn't listed. Its URL is now a 404 for you. Reseed afterwards.

23. **Your thread with replies.** Open `/forum/t/check-your-thread-with-replies/900021`. The opening post has Edit and no Delete, because bob has replied.

24. **Filter counts.** Open `/forum/programming` and open the Filter dropdown. Each choice shows a number after a moment. Tick "Started by me" and the list's length matches the number it showed. Signed out, the choices have no numbers.

## Deleting

25. **Deleted replies.** As `check-student`, open `/forum/t/check-deleted-replies/900022`. Posts 2 and 4 are placeholders that say "Post deleted. This post was deleted by its author.", with no content, author, likes or actions. As `check-moderator`, both show what they said, marked as deleted.

26. **Deleted thread.** As `check-student` (its author), `/forum/t/check-deleted-thread/900023` is a 404, and it isn't in any list or search. As `check-moderator`, the thread opens with the bar "This thread was deleted by a moderator. Only moderators can see it." and a Restore thread button, and nobody can reply. Restore only changes the page for now, so a reload shows it deleted again.

## Moving posts

27. **Posts moved out.** Open `/forum/t/check-posts-moved-out-of-this-thread/900024`. It has posts 1, 2 and 5, with a gap where 3 and 4 were. Its row on `/forum/programming` says 2 replies, with bob as the last poster. `/forum/t/check-posts-moved-out-of-this-thread/900024/3` opens this page.

28. **Posts moved in.** Open `/forum/t/check-posts-moved-into-a-new-thread/900025` in Off-topic. dem4ron's post is the opening post and dem4ron is the thread's author. It kept its like and its edit history.

29. **Moving posts yourself.** As `check-moderator`, open `/forum/t/check-move-posts-yourself/900026` and click Move posts in the moderators' box. The opening post says it can't move, and the deleted reply (3) and the flagged reply (4) have no checkbox. Choose posts 2 and 5 (the answer, with a like and an edit) and move them to an existing thread, such as "Check: Likes". The browser opens that thread at the moved posts, which kept their like and edit history. Back in this thread, it shows as unsolved. Reseed afterwards.

30. **The moderators' box.** As `check-moderator`, open `/forum/t/check-moderator-switches-and-dropdowns/900027`. The box below the glance box has Category, Track (Ruby, shown straight away) and Exercise (Two Fer), and the Locked and Pinned switches. Flip each switch: only that control waits, nothing else greys out, and the thread's tags change. Change the track: the exercise clears. Reseed afterwards.

## Who can see what

31. **Bootcamp.** `/forum/t/check-bootcamp-thread/900028` opens for `check-bootcamper` and `check-moderator`, and is a 404 for `check-student` and signed out. On `/forum`, the bootcamper sees it in All threads with a Bootcamp label and a Bootcamp card. `check-student` has neither, and finds nothing searching "Bootcamp thread".

32. **Moderators' area.** `/forum/t/check-moderators-thread/900029` opens for `check-moderator` and iHiD, and is a 404 for `check-maintainer-admin`, `check-maintainer` and `check-student`. On `/forum/building-exercism`, `check-moderator` has Moderators in the area dropdown and not Maintainer admins.

33. **Maintainer admins' area.** `/forum/t/check-maintainer-admins-thread/900030` opens for `check-maintainer-admin` and iHiD, and is a 404 for `check-moderator`, `check-maintainer` and `check-student`. As `check-maintainer`, Building Exercism offers neither area. As iHiD, it offers both, and All threads lists both threads.

## Flagging

34. **Flag buttons.** As `check-student`, open `/forum/t/check-flag-someone-s-post/900031`. alice's post and the maturing author's reply have a Flag button, and your own reply doesn't. As `check-new-student`, no post has one. Signed out, Flag takes you to sign in.

35. **Flagging a post.** Still as `check-student` on the same thread, flag the maturing author's reply. "Something else" needs more text before Flag post works. Send it: the reply becomes "Post hidden. This post has been hidden while it gets checked by moderators." It stays hidden after a reload, signed out and for `check-new-student`. Reseed afterwards.

## Moderation states

36. **Thread waiting for Jev.** `/forum/t/check-thread-waiting-for-jev/900032` is a 404 for `check-student` and signed out, and isn't in All threads, Programming's count or search. As `check-waiting-for-jev`, it opens with "Only you and the moderators can see this post until it has been checked.", with no Like, Reply or Flag. As `check-moderator`, it opens with "Only its author and the moderators can see this post until it has been checked."

37. **Replies waiting for Jev.** As `check-student`, open `/forum/t/check-replies-waiting-for-jev/900033`. You see the opening post and the maturing author's reply (3), and the untrusted author's reply (2) is missing. The thread's row on `/forum/programming` still says 2 replies, with the maturing author as the last poster. As `check-waiting-for-jev`, reply 2 shows with the awaiting-check note. As `check-moderator`, both replies show.

38. **Flagged reply, approve.** As `check-student`, open `/forum/t/check-flagged-reply-to-approve/900034`. Reply 2 is "Post hidden. This post has been hidden while it gets checked by moderators." As `check-flagged-author`, it shows with "This post has been flagged. Our moderators will check it shortly. It is hidden until then." and no Edit. As `check-moderator`, it shows with "This post needs checking" and Approve, Delete and Disable user. Click Approve, and `check-student` sees it as normal after a reload.

39. **Flagged reply, delete.** As `check-moderator`, open `/forum/t/check-flagged-reply-to-delete/900035` and click Delete on reply 2. Cancel, and nothing changes. Click it again and confirm: it shows as deleted, and it has gone from `/moderation/review/posts`.

40. **Flagged reply, disable its author.** As `check-moderator`, open `/forum/t/check-flagged-reply-whose-author-to-disable/900036` and click Disable user on reply 2. Cancel, and nothing changes. Confirm: `check-author-to-disable` is listed as disabled on `/moderation/users`, and `check-student` sees the reply as deleted. Enable them again on `/moderation/users`, and the reply is back with its buttons.

41. **Flagged opening post.** "Check: Flagged opening post" isn't in `check-student`'s or a signed-out visitor's lists or search, but `/forum/t/check-flagged-opening-post/900037` opens, with the opening post hidden while it gets checked. As `check-moderator`, the opening post has "This post needs checking" and the three buttons.

42. **Reported post by a trusted author.** As `check-student`, open `/forum/t/check-reported-post-by-a-trusted-author/900038`. The reply shows as normal, with your Flag button red. Signed out it shows as normal too. As `check-moderator`, it has "This post needs checking" and the three buttons, and you can still like, quote, reply to it and mark it as the answer. Click Approve: the banner goes, and it leaves `/moderation/review/posts`.

43. **Approved post.** As `check-student`, open `/forum/t/check-approved-post/900039`. The reply shows as normal with your Flag button red. As `check-moderator` it has no banner.

44. **Rejected post.** Open `/forum/t/check-rejected-post/900040`. Reply 2 is "Post deleted". The thread's row on `/forum/programming` says 0 replies, with bob as the last poster.

45. **Started before purgatory.** As `check-student`, find "Check: Started before its author went into purgatory" on `/forum/programming`: its row shows no author. Open `/forum/t/check-started-before-its-author-went-into-purgatory/900041`: the opening post and post 3 are "Post hidden", and bob's reply shows. As `check-purgatory-author`, both of your posts show with "This post has been flagged. Our moderators will check it shortly. It is hidden until then." As `check-moderator`, they have "This post needs checking" and the three buttons.

46. **Started after purgatory.** `/forum/t/check-started-after-its-author-went-into-purgatory/900042` is a 404 for `check-student` and signed out, and isn't in their lists. It opens for `check-purgatory-author` and `check-moderator`.

47. **Reply by an author in purgatory.** As `check-student`, open `/forum/t/check-reply-by-an-author-in-purgatory/900043`. Reply 2 is "Post hidden" and alice's reply 3 shows. As `check-moderator`, click Delete on reply 2 and confirm: it shows as deleted, and `check-purgatory-author` is still listed on `/moderation/review/users`.

48. **Approving an author in purgatory.** As `check-moderator`, open `/forum/t/check-author-in-purgatory-to-approve/900044` and click Approve on the opening post. The confirmation names `check-purgatory-to-approve`. Confirm: `check-student` now sees the opening post, and the author has gone from `/moderation/review/users`.

49. **Thread by a disabled author.** `/forum/t/check-thread-by-a-disabled-author/900045` is a 404 for `check-student` and signed out. As `check-moderator`, it opens, with "Its author is disabled, so others see this post as deleted." on the opening post.

50. **Reply by a disabled author.** As `check-student`, open `/forum/t/check-reply-by-a-disabled-author/900046`. Reply 2 is "Post deleted", and the thread's row on `/forum/programming` says 1 reply, with alice as the last poster. Signing in as `check-disabled-author` fails.

51. **The moderation pages.** As `check-moderator`, open `/moderation/review/posts`. It lists the open items as "Forum post", each with its thread's title, the text, the reason, who flagged it and a link that opens the post in its thread: the flagged replies in 900026, 900034, 900035 and 900036, the flagged opening post in 900037 and the reported reply in 900038. `/moderation/review/users` lists `check-purgatory-author` and `check-purgatory-to-approve`. `/moderation/users` lists `check-disabled-author` as disabled.

## Private messages

52. **Unread conversation.** As `check-pm-maintainer`, open the profile menu: Messages says 2, and its tooltip says "Unread conversations". Open `/messages`: the conversation with `check-pm-unread-sender` shows 3 unread. Open `/messages/900001`: it opens on the "New messages" marker above the last three messages. Wait two seconds with them on screen, and the menu count drops to 1 without a reload.

53. **Read conversation.** `/messages/900002` (with `check-pm-read-sender`) shows no unread count in the list and no "New messages" marker.

54. **Muted conversation.** In `/messages`, the conversation with `check-pm-muted-sender` shows a grey message count, not an unread count, and doesn't count in the menu. Open `/messages/900003` and unmute it: the menu count goes up by one. Mute it again.

55. **Long conversation.** Open `/messages/900004` (60 messages with `check-pm-long-sender`). It opens on the "New messages" marker after message 30. Without scrolling, wait a few seconds and reload: the marker has moved down to the first message you hadn't scrolled to. Scroll to the bottom and wait two seconds: the conversation's unread count goes.

56. **Group conversation.** Open `/messages/900005`. The header and the list name all three other people, each message shows its author, and the title names them.

57. **Message content and your own messages.** Open `/messages/900006`. The first message shows bold, a link, a list and a highlighted code block, and the second shows the map image. The third says "Edited". Your own two messages have Edit and Delete, and the others' don't. Edit one, then delete one.

58. **A conversation you already have.** In `/messages`, click New conversation and choose `check-pm-read-sender`. Half a second later a notice says you already have a conversation with them, with a link that opens `/messages/900002`. Add `check-pm-group-a` and the notice goes.

59. **As a student.** As `check-pm-student`, open `/messages`. There is no New conversation button. `/messages/900007` (from iHiD) has one unread message, and you can reply. `/messages/900001` is a 404.

60. **Live messages.** Sign in as `check-pm-maintainer` in one window and `check-pm-read-sender` in a private window, and open `/messages/900002` in both. A message sent in one appears in the other within a second or two, with no reload. Edit and delete it, and the other window follows. With `/messages/900005` open in the second window, a message in 900002 only moves 900002 to the top of its list with an unread count.
