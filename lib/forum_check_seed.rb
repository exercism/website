require_relative "dev_seed"

# Creates a thread for each forum state that FORUM_CHECKS.md asks someone to
# check by hand, with users whose handles say what they are for. ForumDevSeed
# runs it after the sample threads, once every forum row has been deleted.
# Each thread has a fixed id from DevSeed::FIRST_CHECK_ID, so the list can
# link to it, and a title starting "Check:".
class ForumCheckSeed
  # The users who read the threads, and the authors of the moderation
  # states. An author's trust level decides what happens to their posts:
  # approved users are trusted, Insiders are maturing, and anyone else is
  # untrusted.
  USERS = {
    "check-moderator" => { roles: [:moderator] },
    "check-maintainer" => { roles: [:maintainer] },
    "check-maintainer-admin" => { roles: [:maintainer_admin] },
    "check-bootcamper" => { data: { bootcamp_attendee: true } },
    "check-reporter" => { approved: true },
    "check-trusted-author" => { approved: true },
    "check-waiting-for-jev" => {},
    "check-maturing-author" => { insider: true },
    "check-flagged-author" => { insider: true },
    "check-flagged-opener" => { insider: true },
    "check-author-to-disable" => { insider: true },
    "check-approved-author" => { insider: true },
    "check-rejected-author" => { insider: true },
    "check-purgatory-author" => {},
    "check-purgatory-to-approve" => {},
    "check-disabled-author" => {}
  }.freeze

  def run
    DevSeed.with_trusted_tester do |tester|
      @tester = tester
      seed!
    end
  end

  private
  def seed!
    create_users!
    clear_moderation!
    create_threads!
    # The seeds change posts' statuses and threads' start times directly,
    # without the commands that keep each thread's visibility.
    Forum::Thread::UpdateVisibilities.(Forum::Thread.all)
    Forum::Thread.where(id: DevSeed::FIRST_CHECK_ID..).update_all(reputation_awarded: true)
    add_tester_readings!
    DevSeed.reset_ids!(Forum::Thread)
  end

  # Jev leaves these authors' posts waiting, as he would while he checks them.
  # Every other post is checked, so others see it as normal until the seed
  # does something else to it.
  LEFT_WAITING = %w[check-waiting-for-jev check-maturing-author].freeze

  def user(handle) = @users[handle] || User.find_by!(handle:)
  def tester = @tester.handle
  def category_at(path) = Forum::Category.from_path(path) || raise("forum:seed_dev has no category #{path}")

  # A track from db:seed, or nil if it isn't there, so the thread is about no track.
  def find_track(slug) = slug && Track.find_by(slug:)

  def create_users!
    @users = USERS.to_h do |handle, options|
      data = {}
      data[:insiders_status] = User::Data.insiders_statuses[:active] if options[:insider]
      data.merge!(options.fetch(:data, {}))
      user = DevSeed.user!(handle, roles: options.fetch(:roles, []), data:)
      user.update_column(:moderation_status, User.moderation_statuses[:approved]) if options[:approved]
      [handle, user.reload]
    end
  end

  # Everything moderation recorded about these users, from an earlier run or
  # from checking by hand. ForumDevSeed has already deleted the forum's own.
  def clear_moderation!
    ids = @users.values.map(&:id)
    ModerationItem.where(user_id: ids).or(ModerationItem.where(reporter_id: ids)).delete_all
    ModerationAction.where(user_id: ids).delete_all
    ModerationCheck.where(user_id: ids).delete_all
  end

  # Each thread starts an hour after the one before, so they are listed in
  # the order of FORUM_CHECKS.md, newest last, and the newest started an hour
  # ago. Replies come five minutes apart.
  def thread!(id, title, by:, category:, body:, replies: [], track: nil, exercise: nil, locale: nil, backdate: true)
    thread = DevSeed.with_id(Forum::Thread, id) do
      Forum::Thread::Create.(user(by), category_at(category), "Check: #{title}", body,
        track: find_track(track), exercise: exercise && find_track(track)&.exercises&.find_by(slug: exercise), locale:)
    end
    settle!(thread.first_post, by)
    replies.each { |handle, text| reply!(thread, handle, text) }
    backdate!(thread, id) if backdate
    thread.reload
  end

  def reply!(thread, handle, text, reply_to: nil)
    settle!(Forum::Post::Create.(thread.reload, user(handle), text, reply_to_post: reply_to), handle)
  end

  def edit!(post, handle, text) = settle!(Forum::Post::Update.(post, user(handle), text), post.user.handle)

  def settle!(post, author_handle)
    if post.awaiting_check? && LEFT_WAITING.exclude?(author_handle)
      post.update_column(:moderation_status,
        Forum::Post.moderation_statuses[:checked])
    end
    post
  end

  def backdate!(thread, id)
    started_at = (60 - (id - DevSeed::FIRST_CHECK_ID)).hours.ago
    thread.update_columns(created_at: started_at)
    thread.posts.order(:number).each_with_index do |post, idx|
      posted_at = started_at + (idx * 5).minutes
      post.update_columns(created_at: posted_at, updated_at: posted_at)
    end
  end

  def post(thread, number) = thread.posts.find_by!(number:)

  def report!(post, by: "check-reporter", reason: "This looks like spam to me.")
    Moderation::ReportContent.(post.reload, user(by), reason)
  end

  def moderator = user("check-moderator")

  def create_threads!
    content_threads!
    state_threads!
    reading_threads!
    deletion_threads!
    moving_threads!
    audience_threads!
    moderation_threads!
    area_threads!
  end

  def content_threads!
    thread!(900_001, "Markdown formatting", by: "alice", category: "programming", body: <<~MD,
      ## A heading

      Some **bold**, some *italic*, some `inline code` and a [link to Exercism](https://exercism.org).

      - A bullet
      - Another bullet
        - A nested bullet

      1. A numbered item
      2. Another numbered item

      > A blockquote that goes on long enough to wrap onto a second line on a phone, so the left border can be checked.

      | Language | Typing  |
      | -------- | ------- |
      | Ruby     | Dynamic |
      | Rust     | Static  |

      This sentence has a footnote.[^1] Emoji: 🎉 🚀

      The meetup is at <time datetime="2026-12-24T15:00:00Z">24 Dec 2026, 15:00 UTC</time>.

      ---

      [^1]: The footnote's text, linked back to where it was used.
    MD
      replies: [["bob", <<~MD]])
        This reply has its own footnote.[^1]

        <video src="https://example.com/a.mp4"></video>
        <audio src="https://example.com/a.mp3"></audio>

        <a href="https://exercism.org" class="btn-primary" style="color:red">A link written as HTML</a>

        [^1]: The reply's own note, not the opening post's.
      MD

    long_code = (1..120).map { |n| "puts \"This is line #{n} of 120\"" }.join("\n")
    thread!(900_002, "Code blocks", by: "bob", category: "programming", track: "ruby",
      body: <<~MD, replies: [["alice", <<~MD2], ["dem4ron", <<~MD3]])
        Ruby:

        ```ruby
        def two_fer(name = "you")
          "One for \#{name}, one for me."
        end
        ```

        Python:

        ```python
        def is_prime(n):
            return n > 1 and all(n % d for d in range(2, int(n ** 0.5) + 1))
        ```

        No language:

        ```
        Error: the token you provided is invalid
        ```

        A very long line, which should scroll inside its block:

        ```bash
        exercism download --track=ruby --exercise=two-fer --force && cd ~/exercism/ruby/two-fer && bundle exec ruby two_fer_test.rb --verbose --seed 12345
        ```
      MD
        And a shell one in a reply:

        ```bash
        ls *.rb | entr -c ruby *_test.rb
        ```
      MD2
        A block of 120 lines, which stops at 80% of the window's height and scrolls inside itself:

        ```ruby
        #{long_code}
        ```
      MD3

    thread!(900_003, "Spoilers", by: "dem4ron", category: "programming", body: <<~MD, replies: [["bob", <<~MD2]])
      Try *Wordy* before opening these.

      <details><summary>A small hint</summary>

      Read the words left to right and keep a running total.

      </details>

      <details><summary>The resolution, with code</summary>

      ```ruby
      total = numbers.shift
      operations.each { |op, n| total = total.public_send(op, n) }
      ```

      </details>
    MD
      A spoiler in a reply, with no summary of its own:

      <details>

      Hidden text in a reply.

      </details>
    MD2

    thread!(900_004, "Math", by: "erikSchierboom", category: "programming", body: <<~MD)
      Inline math sits in the line: the area is [math]\\pi r^2[/math].

      A block is centred on its own line:

      [math]\\frac{-b \\pm \\sqrt{b^2 - 4ac}}{2a}[/math]

      A mistake shows its TeX and KaTeX's message: [math]\\frac{a[/math]

      Math in code stays as written: `[math]x^2[/math]`

      A very wide equation scrolls sideways on a phone:

      [math]a_1 + a_2 + a_3 + a_4 + a_5 + a_6 + a_7 + a_8 + a_9 + a_{10} + a_{11} + a_{12} + a_{13} + a_{14} + a_{15} + a_{16} + a_{17} + a_{18} + a_{19} + a_{20} = \\sum_{i=1}^{20} a_i[/math]
    MD
    limits = (1..21).map { |n| "[math]x_{#{n}}[/math]" }.join(" ")
    long_expression = (1..130).map { |n| "x_{#{n}}" }.join("+")
    reply!(Forum::Thread.find(900_004), "bob", <<~MD)
      A post draws at most 20 expressions, so the 21st shows as code: #{limits}

      An expression over 500 characters shows as code: [math]#{long_expression}[/math]

      An expression that defines a macro shows as code: [math]\\def\\a{x}\\a[/math]
    MD
    backdate!(Forum::Thread.find(900_004), 900_004)

    image = UploadedImage.create!(
      user: user("alice"),
      file: { io: File.open(Rails.root.join("app", "images", "world-map.png")), filename: "world-map.png", content_type: "image/png" }
    )
    thread!(900_005, "Images", by: "alice", category: "support/other", body: <<~MD)
      An uploaded image:

      ![A map of the world](#{image.url})

      An image from another site shows as a link until we have a copy (development doesn't make copies):

      ![A cat](https://upload.wikimedia.org/wikipedia/commons/3/3a/Cat03.jpg)
    MD

    mentions = thread!(900_006, "Mentions and quotes", by: "alice", category: "programming", body: <<~MD,
      Mentions: @#{tester}, @bob and @someone-who-does-not-exist.

      The best way to learn a language is to write a lot of small programs in it, and to read other people's.
    MD
      replies: [["bob", "I agree that reading other people's code teaches a lot."]])
    reply!(mentions, "dem4ron", <<~MD, reply_to: post(mentions, 1))
      alice wrote:
      > The best way to learn a language is to write a lot of small programs in it, and to read other people's.

      This quote is from the opening post, so clicking it jumps there.
    MD
    reply!(mentions, "erikSchierboom", "This reply replies to bob's post, so it says so above it.", reply_to: post(mentions, 2))
    reply!(mentions, "dem4ron", <<~MD)
      @bob wrote:
      > I agree that reading other people's code teaches a lot.

      This quote is written the older way, with an @mention.
    MD
    backdate!(mentions, 900_006)
  end

  def state_threads!
    long = thread!(900_007, "Long thread that paginates", by: "alice", category: "off-topic",
      body: "This thread has 45 posts, so it has three pages of 20.",
      replies: (2..45).map { |n| [%w[bob dem4ron erikSchierboom alice][n % 4], "This is post #{n} of 45."] })

    edited = thread!(900_008, "Edited posts", by: "bob", category: "programming",
      body: "The first version of the opening post.",
      replies: [["alice", "The first version of alice's reply."]])
    edit!(post(edited, 1), "bob", "The second version of the opening post.")
    edit!(post(edited, 1), "bob", "The third version of the opening post, with a **bold** change.")
    edit!(post(edited, 2), "check-moderator", "A moderator edited alice's reply.")

    liked = thread!(900_009, "Likes", by: "dem4ron", category: "off-topic",
      body: "Everyone liked this opening post.",
      replies: [["bob", "#{tester} liked this reply, so its heart is filled in for them."],
                ["alice", "Nobody liked this reply."]])
    ["alice", "bob", "erikSchierboom", tester, "check-trusted-author"].each { |h| Forum::Post::Like.(post(liked, 1), user(h)) }
    Forum::Post::Like.(post(liked, 2), user(tester))
    Forum::Post::Like.(post(liked, 2), user("alice"))
    long.posts.where(number: [3, 30]).find_each { |p| Forum::Post::Like.(p, user(tester)) }

    solved = thread!(900_010, "Resolved by its author", by: tester, category: "programming", track: "ruby",
      body: "How do I count words in a string?",
      replies: [["bob", "Have you tried `split`?"], ["alice", <<~MD]])
        Use `tally` on the words. The resolution box shouldn't show the code or the spoiler below.

        ```ruby
        text.downcase.scan(/\\w+/).tally
        ```

        <details><summary>Why tally?</summary>

        It counts each distinct element.

        </details>
      MD
    Forum::Thread::MarkResolution.(solved, post(solved, 3), user(tester))

    on_page_two = thread!(900_011, "Resolved by a moderator, resolution on page 2", by: "bob", category: "programming",
      body: "The resolution of this thread is post 24, on the second page.",
      replies: (2..26).map do |n|
        [%w[alice dem4ron erikSchierboom][n % 3], n == 24 ? "This is the resolution, post 24." : "This is post #{n}."]
      end)
    Forum::Thread::MarkResolution.(on_page_two, post(on_page_two, 24), moderator)

    pinned = thread!(900_012, "Pinned thread", by: "erikSchierboom", category: "programming",
      body: "This thread is pinned, so it is first in Programming's list.")
    Forum::Thread::Update.(pinned, pinned: true)

    locked = thread!(900_013, "Locked thread", by: "bob", category: "programming",
      body: "A moderator locked this thread.",
      replies: [["alice", "A reply from before it was locked."]])
    Forum::Thread::Update.(locked, locked: true)

    thread!(900_014, "Thread about an exercise", by: "alice", category: "programming", track: "ruby", exercise: "two-fer",
      body: "This thread is about Ruby's Two Fer exercise.",
      replies: [["bob", "So its breadcrumbs end with Ruby and Two Fer."]])

    thread!(900_015, "Announcement", by: "check-moderator", category: "announcements-and-behind-the-scenes",
      body: "Only moderators can start threads here, but anyone can reply.",
      replies: [["bob", "A student's reply to an announcement."]])
  end

  def reading_threads!
    unread = thread!(900_016, "Unread posts", by: "bob", category: "programming",
      body: "#{tester} watches this thread and has read up to post 3.",
      replies: (2..6).map { |n| [%w[alice dem4ron][n % 2], "This is post #{n}."] })
    Forum::Thread::Watch.(unread, user(tester))

    thread!(900_054, "Newer posts in a thread you don't watch", by: "bob", category: "programming",
      body: "#{tester} has read up to post 2 of this thread, and doesn't watch it.",
      replies: (2..4).map { |n| [%w[alice dem4ron][n % 2], "This is post #{n}."] })

    thread!(900_017, "New thread you haven't opened", by: "alice", category: "off-topic",
      body: "#{tester} has never opened this thread.")

    watched = thread!(900_018, "Thread you watch", by: "dem4ron", category: "programming",
      body: "#{tester} watches this thread without having written in it.")
    Forum::Thread::Watch.(watched, user(tester))

    muted = thread!(900_019, "Thread you muted", by: "alice", category: "programming",
      body: "#{tester} replied here, then muted the thread.",
      replies: [[tester, "My reply, from before I muted it."]])
    Forum::Thread::Unwatch.(muted, user(tester))

    thread!(900_020, "Your thread with no replies", by: tester, category: "support/questions",
      body: "Nobody else has replied, so #{tester} can delete this thread.")

    thread!(900_021, "Your thread with replies", by: tester, category: "support/questions",
      body: "Someone else has replied, so #{tester} can't delete this thread.",
      replies: [["bob", "A reply from someone else."]])

    Forum::Category::Watch.(category_at("support"), user(tester))
  end

  def deletion_threads!
    replies = thread!(900_022, "Deleted replies", by: "alice", category: "programming",
      body: "Posts 2 and 4 were deleted, so the numbers jump from 1 to 3 and from 3 to 5.",
      replies: [["bob", "bob deleted this reply himself."], ["dem4ron", "A reply that wasn't deleted."],
                ["erikSchierboom", "A moderator deleted this reply."], [tester, "#{tester}'s reply, to delete."]])
    reply!(replies, "bob", "A reply to #{tester}'s reply.", reply_to: post(replies, 5))
    reply!(replies, "alice", "A reply to post 3.", reply_to: post(replies, 3))
    backdate!(replies, 900_022)
    Forum::Post::Delete.(post(replies, 2), actor: user("bob"))
    Forum::Post::Delete.(post(replies, 4), actor: moderator)

    thread!(900_023, "Thread for a moderator to delete", by: "alice", category: "programming",
      body: "A moderator can delete this thread from their box beside it.",
      replies: [["bob", "A reply that goes with the thread."]])

    cleared = thread!(900_047, "Opening post deleted by its author", by: tester, category: "support/questions",
      body: "#{tester} deleted this opening post after bob replied, so the thread stays.",
      replies: [["bob", "bob's reply, which keeps the thread."], [tester, "#{tester}'s own reply."]])
    Forum::Post::Delete.(post(cleared, 1), actor: user(tester))
  end

  def moving_threads!
    source = thread!(900_024, "Posts moved out of this thread", by: "alice", category: "programming",
      body: "Posts 3 and 4 moved to their own thread, so this thread jumps from post 2 to post 5.",
      replies: [["bob", "Post 2 stayed."], ["dem4ron", "Post 3 moved. It has a like and an edit."],
                ["erikSchierboom", "Post 4 moved."], ["bob", "Post 5 stayed."]])
    edit!(post(source, 3), "dem4ron", "Post 3 moved. It has a like and an edit (this is the edit).")
    Forum::Post::Like.(post(source, 3), user("alice"))
    DevSeed.with_id(Forum::Thread, 900_025) do
      Forum::Thread::MovePosts.([post(source, 3).id, post(source, 4).id], source,
        Forum::Thread.new(title: "Check: Posts moved into a new thread", category: category_at("off-topic")))
    end

    practice = thread!(900_026, "Move posts yourself", by: "bob", category: "programming",
      body: "Moderators can practise moving posts here.",
      replies: [["alice", "A normal reply."], ["dem4ron", "A deleted reply."],
                ["check-flagged-author", "A flagged reply."], ["erikSchierboom", "The resolution, with a like and an edit."],
                ["alice", "Another normal reply."]])
    Forum::Post::Delete.(post(practice, 3), actor: user("dem4ron"))
    report!(post(practice, 4))
    edit!(post(practice, 5), "erikSchierboom", "The resolution, with a like and an edit (this is the edit).")
    Forum::Post::Like.(post(practice, 5), user("bob"))
    Forum::Thread::MarkResolution.(practice.reload, post(practice, 5), user("bob"))

    thread!(900_027, "Moderator switches and dropdowns", by: "alice", category: "programming", track: "ruby", exercise: "two-fer",
      body: "Moderators can lock, pin and sort this thread.",
      replies: [["bob", "A reply."]])
  end

  def audience_threads!
    thread!(900_028, "Bootcamp thread", by: "check-bootcamper", category: "bootcamp",
      body: "Only bootcamp members and moderators can see this thread.")
    thread!(900_029, "Moderators' thread", by: "check-moderator", category: "building-exercism/moderators",
      body: "Only moderators can see this thread.")
    thread!(900_030, "Maintainer admins' thread", by: "check-maintainer-admin", category: "building-exercism/maintainer-admins",
      body: "Only maintainer admins and admins can see this thread.")
  end

  # Only Exercises & Content threads are about a track, and only Translation
  # threads are about a language. Each language has a pinned glossary thread,
  # which is older than the other threads, so pinning is what puts it first.
  def area_threads!
    glossary = thread!(900_050, "Glossary pt-BR", by: "erikSchierboom", category: "support/translation", locale: "pt-BR",
      body: "The terms we use when translating Exercism into Brazilian Portuguese.")
    Forum::Thread::Update.(glossary, pinned: true)
    thread!(900_051, "Translation question pt-BR", by: "alice", category: "support/translation", locale: "pt-BR",
      body: "How should we translate \"mentoring\"?")
    thread!(900_052, "Translation question de", by: "bob", category: "support/translation", locale: "de",
      body: "Should we use \"du\" or \"Sie\"?")
    thread!(900_053, "Exercise content problem", by: "alice", category: "support/exercises-and-content", track: "ruby",
      exercise: "two-fer", body: "The instructions for Two Fer don't match its tests.")
  end

  def moderation_threads!
    thread!(900_031, "Flag someone's post", by: "alice", category: "programming",
      body: "A trusted author's opening post.",
      replies: [["check-maturing-author", "A maturing author's reply."], [tester, "#{tester}'s own reply."]])

    thread!(900_032, "Thread waiting for Jev", by: "check-waiting-for-jev", category: "programming",
      body: "An untrusted author's new thread, which Jev hasn't checked yet.")

    waiting = thread!(900_033, "Replies waiting for Jev", by: "alice", category: "programming",
      body: "The thread has two replies that Jev hasn't checked yet.",
      replies: [["check-waiting-for-jev", "An untrusted author's reply. Only its author and moderators see it."],
                ["check-maturing-author", "A maturing author's reply. Everyone sees it while Jev checks it."]])
    raise "Jev's checks ran" unless post(waiting,
      2).moderation_unchecked_presume_unsafe? && post(waiting, 3).moderation_unchecked_presume_safe?

    flagged_thread!(900_034, "Flagged reply to approve")
    flagged_thread!(900_035, "Flagged reply to delete")
    flagged_thread!(900_036, "Flagged reply whose author to disable", author: "check-author-to-disable")

    opener = thread!(900_037, "Flagged opening post", by: "check-flagged-opener", category: "programming",
      body: "Someone flagged this opening post and nobody else has replied, " \
            "so the thread is in nobody's lists but its author's and moderators'.")
    report!(post(opener, 1))

    answered = thread!(900_048, "Flagged opening post with a reply", by: "check-flagged-opener", category: "programming",
      body: "Someone flagged this opening post, but bob has replied, so the thread is listed for everyone.",
      replies: [["bob", "A reply that keeps the thread listed."]])
    report!(post(answered, 1))

    reported = thread!(900_038, "Reported post by a trusted author", by: "bob", category: "programming",
      body: "#{tester} reported the reply below. Its author is trusted, so it stays visible while a moderator checks it.",
      replies: [["check-trusted-author", "A trusted author's reply that #{tester} reported."]])
    report!(post(reported, 2), by: tester)

    approved = thread!(900_039, "Approved post", by: "bob", category: "programming",
      body: "#{tester} flagged the reply below, and a moderator approved it.",
      replies: [["check-approved-author", "A reply that a moderator approved."]])
    report!(post(approved, 2), by: tester)
    Moderation::ApprovePost.(post(approved, 2).reload, moderator)

    rejected = thread!(900_040, "Rejected post", by: "bob", category: "programming",
      body: "A moderator rejected the reply below, which deleted it.",
      replies: [["check-rejected-author", "A reply that a moderator rejected."]])
    report!(post(rejected, 2))
    Moderation::UpdateContentStatus.(post(rejected, 2).reload, :rejected, actor: moderator)

    purgatory_threads!
    disabled_threads!
  end

  def flagged_thread!(id, title, author: "check-flagged-author")
    thread = thread!(id, title, by: "bob", category: "programming",
      body: "Someone flagged the reply below.",
      replies: [[author, "A flagged reply."], ["alice", "A normal reply."]])
    report!(post(thread, 2))
  end

  # The authors start in good standing, so their posts are checked, and then
  # a report on one of their posts puts them in purgatory.
  def purgatory_threads!
    replied = thread!(900_041, "Thread by an author in purgatory", by: "check-purgatory-author", category: "programming",
      body: "check-purgatory-author is in purgatory, and bob has replied, so the thread stays visible.",
      replies: [["bob", "A reply from bob."], ["check-purgatory-author", "The author's own reply."]])
    thread!(900_042, "Thread by an author in purgatory with no replies", by: "check-purgatory-author", category: "programming",
      body: "check-purgatory-author is in purgatory, and nobody else has replied, so only they and moderators see it.")
    thread!(900_043, "Reply by an author in purgatory", by: "bob", category: "programming",
      body: "check-purgatory-author replied below, before they went into purgatory.",
      replies: [["check-purgatory-author", "A reply by an author who is now in purgatory."], ["alice", "A normal reply."]])
    to_approve = thread!(900_044, "Author in purgatory to approve", by: "check-purgatory-to-approve", category: "programming",
      body: "check-purgatory-to-approve is in purgatory. Approving them shows everything they wrote.",
      replies: [["bob", "A reply from bob."]])
    report!(post(replied, 3))
    report!(post(to_approve, 1))
    raise "check-purgatory-author isn't in purgatory" unless user("check-purgatory-author").reload.in_purgatory?
  end

  def disabled_threads!
    thread!(900_045, "Thread by a disabled author", by: "check-disabled-author", category: "programming",
      body: "A moderator disabled the author of this thread, and bob has replied, so the thread stays visible.",
      replies: [["bob", "A reply from bob."]])
    thread!(900_049, "Thread by a disabled author with no replies", by: "check-disabled-author", category: "programming",
      body: "A moderator disabled the author of this thread, and nobody else has replied, so only moderators see it.")
    thread!(900_046, "Reply by a disabled author", by: "bob", category: "programming",
      body: "A moderator disabled the author of the reply below.",
      replies: [["check-disabled-author", "A reply by an author who is now disabled."], ["alice", "A normal reply."]])
    Moderation::UpdateUserStatus.(user("check-disabled-author"), :disabled, moderator)
  end

  # The tester has read every thread, apart from the ones about reading.
  def add_tester_readings!
    student = user(tester)
    Forum::Thread.where.not(id: [900_016, 900_017, 900_054]).find_each do |thread|
      Forum::Thread::UpdateReading.(thread, student, thread.last_post_number)
    end
    Forum::Thread::UpdateReading.(Forum::Thread.find(900_016), student, 3)
    Forum::Thread::UpdateReading.(Forum::Thread.find(900_054), student, 2)
  end
end
