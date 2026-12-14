require_relative "dev_seed"
require_relative "forum_check_seed"

# Builds the sample forum for development, as bin/rails forum:seed_dev. It needs
# the users from db/seeds.rb, and creates ihid-42, a moderator, if db:seed
# hasn't. After the sample threads, ForumCheckSeed adds a thread for each
# check in FORUM_CHECKS.md. Running it again deletes every forum row and
# starts afresh.
class ForumDevSeed
  MODERATOR = "ihid-42".freeze
  HANDLES = %W[iHiD erikSchierboom dem4ron alice bob #{MODERATOR}].freeze

  # Returns a summary of what it created.
  def run
    raise "forum:seed_dev only runs in development" unless Rails.env.development?

    DevSeed.without_background_jobs do
      clear!
      create_threads!
      skip_moderation!
      add_likes!
      add_readings!
      add_watches!
      ForumCheckSeed.new.run
      update_counts!
    end
    "Created #{Forum::Thread.count} threads, " \
         "#{Forum::Post.count} posts, #{Forum::Like.count} likes and #{Forum::ThreadWatch.count} watches. " \
         "FORUM_CHECKS.md lists what to check."
  end

  private
  def users
    @users ||= begin
      create_moderator!
      find_users
    end
  end

  # db/seeds.rb doesn't create this user. Being a moderator, it sees the
  # moderator features: deleting and editing anyone's posts, and replying in
  # locked threads.
  def create_moderator!
    user = User.find_by(handle: MODERATOR)
    unless user
      user = User.create!(handle: MODERATOR, email: "#{MODERATOR}@exercism.org", name: "iHiD 42", password: "password")
      user.confirm
      user.update!(accepted_privacy_policy_at: Time.current, accepted_terms_at: Time.current)
    end

    # The user may already exist from an earlier run or db:seed without the role.
    user.update!(roles: (user.roles.to_a + [:moderator]).uniq) unless user.moderator?
  end

  def find_users
    User.where(handle: HANDLES).index_by(&:handle).tap do |found|
      missing = HANDLES - found.keys
      raise "forum:seed_dev needs these dev users: #{missing.join(', ')}" if missing.any?
    end
  end

  def user(handle) = users.fetch(handle)

  def clear!
    clear_moderation!
    # Their posts are about to go, and a notification can't load without its post.
    User::Notification.where(type: User::Notifications::AboutForum::TYPES).delete_all
    forum_image_references = UploadedImage::Reference.where(referencer_type: [Forum::Post.name, Forum::Draft.name])
    forum_image_ids = forum_image_references.pluck(:uploaded_image_id)
    forum_image_references.delete_all
    Forum::Thread.update_all(resolution_post_id: nil, resolution_marked_by_id: nil)
    [Forum::ThreadReputationCheck, Forum::ThreadAnonymousView, Forum::ThreadReading, Forum::ThreadWatch, Forum::CategoryWatch,
     Forum::Like, Forum::PostRevision, Forum::Draft].each(&:delete_all)
    Forum::Post.update_all(reply_to_post_id: nil)
    Forum::Post.delete_all
    Forum::Thread.delete_all
    # Images that something outside the forum shows, such as a message, stay.
    UploadedImage.where(id: forum_image_ids).where.missing(:references).find_each { |image| image.file.purge && image.destroy }
  end

  # What moderation recorded about forum posts. Nothing else deletes it, and
  # the moderation pages would list items for posts that are gone.
  def clear_moderation!
    post = Forum::Post.name
    ModerationItem.where(subject_type: post).or(ModerationItem.where(record_type: post)).delete_all
    ModerationAction.where(subject_type: post).delete_all
    ModerationCheck.where(record_type: post).delete_all
  end

  # The jobs that would work out each thread's counts and People column were
  # dropped (see DevSeed.without_background_jobs), so they are worked out here.
  def update_counts!
    Forum::Thread.find_each do |thread|
      Forum::Thread::UpdateCounts.(thread)
      Forum::Thread::UpdatePosters.(thread)
    end
  end

  # A category from its path, such as "support/account".
  def category(path) = Forum::Category.from_path(path) || raise("forum:seed_dev has no category #{path}")

  def create_threads!
    image = UploadedImage.create!(
      user: user("alice"),
      file: { io: File.open(Rails.root.join("app", "images", "favicon.png")), filename: "test-output.png", content_type: "image/png" }
    )

    threads = thread_specs(image.url)
    threads.each_with_index do |spec, idx|
      # Spread the threads over the last six weeks, oldest first, so that the
      # most recent few count as "new". The newest starts two days ago, so its
      # replies (five hours apart) are still in the past.
      days_ago = 42 - (idx * 40.0 / [threads.size - 1, 1].max)
      started_at = days_ago.days.ago.change(hour: 9 + (idx % 10))
      thread = Forum::Thread::Create.(
        user(spec[:by]), category(spec[:category]), spec[:title], spec[:body],
        track: track_for(spec[:track]), exercise: exercise_for(spec[:track], spec[:exercise])
      )
      thread.update_columns(created_at: started_at, updated_at: started_at, last_posted_at: started_at)
      thread.first_post.update_columns(created_at: started_at, updated_at: started_at)

      posts = (spec[:replies] || []).each_with_index.map do |(handle, body), reply_idx|
        posted_at = started_at + ((reply_idx + 1) * 5).hours
        post = Forum::Post::Create.(thread.reload, user(handle), body)
        post.update_columns(created_at: posted_at, updated_at: posted_at)
        thread.update_columns(last_posted_at: posted_at)
        post
      end

      thread.update_columns(pinned_at: started_at) if spec[:pinned]
      Forum::Thread::MarkResolution.(thread, posts[spec[:resolution] - 1], thread.user) if spec[:resolution]
      if spec[:edit]
        post = thread.first_post
        Forum::Post::Update.(post, post.user, "#{post.content_markdown}\n\n**Edit:** #{spec[:edit]}")
      end
    end
  end

  # The sample posts are written as several dev users, and most of them aren't
  # trusted, so moderation would hide their posts until Jev checks them. They
  # show as posts from before moderation, and the queued checks then leave them alone.
  def skip_moderation! = Forum::Post.update_all(moderation_status: Forum::Post.moderation_statuses[:skipped])

  # The tracks and exercises come from db:seed. A thread about one that isn't
  # there is about no track.
  def track_for(slug) = slug && Track.find_by(slug:)

  def exercise_for(track_slug, slug)
    track = track_for(track_slug)
    track && slug && track.exercises.find_by(slug:)
  end

  # Everyone except the author likes a few posts.
  def add_likes!
    random = Random.new(42)
    Forum::Post.includes(:thread).find_each do |post|
      users.values.reject { |u| u.id == post.user_id }.each do |liker|
        Forum::Post::Like.(post, liker) if random.rand < 0.3
      end
    end
  end

  # iHiD has read some threads fully and some partly, and has never opened
  # the newest ones, so the unread and new lists have something in them.
  def add_readings!
    ihid = user("iHiD")
    Forum::Thread.order(:created_at).each_with_index do |thread, idx|
      next if thread.created_at > 10.days.ago && idx.even?

      last_read = (idx % 3).zero? ? [thread.posts_count - 1, 1].max : thread.posts_count
      Forum::Thread::UpdateReading.(thread, ihid, last_read)
    end
  end

  # Writing in a thread has already made its author and repliers watch it. This
  # adds a few more threads and categories for iHiD, and mutes one thread he
  # wrote in, so that "I'm watching" lists some threads and leaves others out.
  def add_watches!
    ihid = user("iHiD")
    Forum::Thread.where.not(user_id: ihid.id).order(:id).limit(4).each { |thread| Forum::Thread::Watch.(thread, ihid) }
    Forum::Thread.where(user_id: ihid.id).order(:id).last&.then { |thread| Forum::Thread::Unwatch.(thread, ihid) }
    %w[programming building-exercism].each { |path| Forum::Category::Watch.(category(path), ihid) }
  end

  def thread_specs(image_url)
    [
      {
        category: "announcements-and-behind-the-scenes", by: "ihid-42", pinned: true,
        title: "Welcome to Exercism's new forum",
        body: <<~MD,
          Hello everyone, and welcome to the new forum!

          We've moved the forum into Exercism itself, so you sign in with your normal Exercism account and your profile, reputation and flair come with you.

          A few things to know:

          - **Categories** group threads by topic. Language questions live under *Programming*.
          - **Tags** help people find threads across categories.
          - If someone answers your question, mark their reply as the **resolution** so others can find it.

          > Be kind, be curious, and assume good intent.

          If anything looks broken, post in *Exercism Support*.
        MD
        replies: [
          ["erikSchierboom", "This looks great, @ihid. Nice to have everything in one place."],
          ["alice", "Love that my flair shows up here now :tada:"],
          ["bob", "Is there a way to follow a category? I mostly read the Rust one."],
          ["iHiD", "@bob Not yet. Notifications are coming in a later release."]
        ]
      },
      {
        category: "programming", track: "ruby", exercise: "word-count", by: "alice", resolution: 2,
        title: "Why does my Ruby hash lose its default value after dup?",
        body: <<~MD,
          I'm working on the *Word Count* exercise and noticed something odd. I create a hash with a default, then `dup` it:

          ```ruby
          counts = Hash.new(0)
          copy = counts.dup
          copy["hello"] += 1
          puts copy["missing"]
          ```

          That prints `0` as I'd expect. But when I build the copy with `to_h` the default disappears:

          ```ruby
          copy = counts.to_h
          puts copy["missing"].inspect # => nil
          ```

          Is this a bug or am I misunderstanding something?
        MD
        replies: [
          ["bob", "I think `to_h` returns a plain hash, but I'm not sure why."],
          ["dem4ron", <<~MD],
            It's expected behaviour. `Hash#dup` copies the default value along with the contents, but `Hash#to_h` on a plain `Hash` returns `self`... unless you pass a block. With a block it builds a **new** hash, and new hashes have no default.

            ```ruby
            h = Hash.new(0)
            h.to_h.equal?(h)            # => true
            h.to_h { |k, v| [k, v] }.default # => nil
            ```

            So check whether your code is going through the block form somewhere.
          MD
          ["alice", "That was it, I had a `to_h { ... }` further up. Thanks!"]
        ]
      },
      {
        category: "programming", track: "python", exercise: "sieve", by: "bob",
        title: "List comprehension or generator expression for large inputs?",
        body: <<~MD,
          For the *Sieve* exercise I wrote:

          ```python
          primes = [n for n in range(2, limit + 1) if is_prime(n)]
          ```

          A mentor suggested a generator instead. When does that actually matter?
        MD
        replies: [
          ["erikSchierboom", <<~MD],
            A list comprehension builds the whole list in memory straight away. A generator expression produces values one at a time:

            ```python
            primes = (n for n in range(2, limit + 1) if is_prime(n))
            ```

            For a sieve you return the full list anyway, so the difference is small. It matters when you only need the first few values or you stream them somewhere.
          MD
          ["bob", "Makes sense. I'll keep the list since the tests want one."]
        ]
      },
      {
        category: "support/account", by: "ihid-42",
        title: "CLI says my token is invalid after I reset my password",
        body: <<~MD,
          After resetting my password, `exercism submit` fails with:

          ```
          Error: the token you provided is invalid
          ```

          I tried `exercism configure` again but it still fails. Any ideas?
        MD
        replies: [
          ["iHiD", "Resetting your password doesn't change your CLI token. " \
                   "Could you check the token in your settings matches the one in `~/.config/exercism/user.json`?"],
          ["ihid-42", "They were different! I must have copied an old one. Working now."]
        ]
      },
      {
        category: "programming", by: "erikSchierboom",
        title: "How do you give feedback on code that already passes every test?",
        body: <<~MD,
          I often get solutions that are correct but hard to read. I never know how hard to push.

          What do other mentors do? Do you suggest a full rewrite, or pick one thing?
        MD
        replies: [
          ["dem4ron", "I pick the one change that teaches the most, and mention the rest briefly at the end."],
          ["alice", <<~MD],
            I ask a question first, like:

            > What would happen to this method if we added a fourth case?

            People learn more when they spot it themselves.
          MD
          ["iHiD", "Both great approaches. Starting with something positive also helps a lot."]
        ]
      },
      {
        category: "programming", track: "rust", by: "dem4ron", resolution: 1,
        title: "Borrow checker error when returning a reference from a loop",
        body: <<~MD,
          This function won't compile, and I don't understand the error:

          ```rust
          fn longest<'a>(words: &'a [String]) -> &'a str {
              let mut best = String::new();
              for w in words {
                  if w.len() > best.len() {
                      best = w.clone();
                  }
              }
              &best
          }
          ```

          ```
          error[E0515]: cannot return reference to local variable `best`
          ```
        MD
        replies: [
          ["bob", <<~MD],
            `best` is a new `String` owned by the function, so it's dropped when the function returns. Keep a reference into `words` instead:

            ```rust
            fn longest<'a>(words: &'a [String]) -> &'a str {
                let mut best: &str = "";
                for w in words {
                    if w.len() > best.len() {
                        best = w;
                    }
                }
                best
            }
            ```
          MD
          ["dem4ron", "Of course. No clone needed either. Thank you!"]
        ]
      },
      {
        category: "off-topic", by: "alice",
        title: "Which language did you learn second, and why?",
        body: "I started with Python and I'm deciding between Go and Rust next. " \
              "What did you pick as your second language, and would you choose it again?",
        replies: [
          ["bob", "Ruby, because of Rails. I'd pick it again."],
          ["erikSchierboom", "C#, for work. Later F#, which changed how I think about code."],
          ["dem4ron", "JavaScript, because I wanted to build things in the browser."],
          ["ihid-42", "Go. It's small enough to learn in a week."]
        ]
      },
      {
        category: "support/other", by: "bob",
        title: "Test output screenshot looks cut off on mobile",
        body: <<~MD,
          When I run the tests in the online editor on my phone, the output panel cuts off the last line. Here's a screenshot:

          ![The test output panel](#{image_url})

          This is Safari on iOS.
        MD
        replies: [
          ["dem4ron", "Thanks for the screenshot. I can reproduce it on a small screen and will look into it."]
        ]
      },
      {
        category: "programming", track: "python", exercise: "wordy", by: "ihid-42",
        title: "Hint wanted for Wordy (no full answers please)",
        body: <<~MD,
          I'm stuck on *Wordy*. I can parse "What is 5 plus 3?" but chaining operations breaks.

          Please put any answers in a spoiler so I can try first.
        MD
        replies: [
          ["alice", <<~MD],
            Here's a nudge. Think about how you'd do it on paper, left to right.

            <details><summary>Bigger hint</summary>

            Keep a running total. Read one operator and one number at a time, apply it to the total, and repeat until the words run out.

            </details>
          MD
          ["ihid-42", "The running total did it. Thanks for not spoiling it!"]
        ]
      },
      {
        category: "announcements-and-behind-the-scenes", by: "ihid-42",
        title: "Mentoring testimonials are now shown on profiles",
        body: "When a student leaves you a testimonial, it now appears on your public profile. " \
              "You can hide any testimonial from your mentoring settings.",
        edit: "You can also reveal hidden testimonials again later.",
        replies: [
          ["erikSchierboom", "Lovely. Some of these are really heartwarming to read."]
        ]
      },
      {
        category: "programming", track: "ruby", by: "bob",
        title: "Is `unless ... else` ever acceptable in Ruby?",
        body: "The Ruby style guide says to avoid `unless` with `else`. Are there cases where you think it reads better?",
        replies: [
          ["alice", "I've never seen one where flipping it to `if` didn't read better."],
          ["iHiD", "Same. If you need an `else`, start with the positive case."]
        ]
      },
      {
        category: "building-exercism/moderators", by: "iHiD",
        title: "Plan for moving the forum off Discourse",
        body: <<~MD,
          Steps:

          1. Build the forum API in the website.
          2. Build the front-end at `/forum`.
          3. Import Discourse's threads, keeping their ids.
          4. Redirect the old URLs.
        MD
        replies: [
          ["erikSchierboom", "Sounds good. Should we freeze Discourse during the import?"],
          ["iHiD", "Yes, read-only for a day."]
        ]
      },
      {
        category: "off-topic", by: "dem4ron",
        title: "What's your editor setup for practising exercises locally?",
        body: "I use VS Code with the Exercism CLI and a terminal split. Do you have a setup that makes the test loop faster?",
        replies: [
          ["bob", "Neovim, plus a file watcher that reruns the tests on save:\n\n```bash\nls *.rb | entr -c ruby *_test.rb\n```"],
          ["alice", "`entr` is brilliant, thanks for sharing."]
        ]
      },
      {
        category: "programming", track: "rust", by: "alice",
        title: "How do I run only the ignored tests in Rust?",
        body: "The Rust track marks most tests with `#[ignore]`. Is there a way to run only those, without editing the file?",
        replies: [
          ["dem4ron", "Yes:\n\n```bash\ncargo test -- --ignored\n```\n\nOr `--include-ignored` to run everything."]
        ],
        resolution: 1
      },
      {
        category: "support/account", by: "alice",
        title: "Can I change my handle?",
        body: "I signed up with a handle I no longer like. Is it possible to change it without losing my solutions?",
        replies: [
          ["iHiD", "Yes, in your account settings. Your solutions and reputation stay with you, " \
                   "and old profile links will stop working."]
        ]
      },
      {
        category: "programming", track: "python", by: "erikSchierboom",
        title: "Do you use type hints in your Exercism solutions?",
        body: "Python's type hints are optional. Do you add them to exercise solutions, and do mentors comment on them?",
        replies: [
          ["bob", "I add them to function signatures only."],
          ["ihid-42", "I've started adding them, and running `mypy` caught a real bug in *Grade School*."]
        ]
      },
      {
        category: "off-topic", by: "bob",
        title: "Tips for keeping a daily practice habit",
        body: "I keep starting streaks and dropping them after a week. How do you keep going?",
        replies: [
          ["alice", "Make the daily goal tiny. One test passing counts."],
          ["erikSchierboom", "I practise at the same time every morning, before email."],
          ["dem4ron", "Pair with a friend and check in with each other."]
        ]
      },
      {
        category: "programming", by: "alice",
        title: "First mentoring session done!",
        body: "I just finished my first mentoring discussion. The student was lovely. Any tips for the next ones?",
        replies: [
          ["iHiD", "Congratulations! Read the exercise's mentor notes first. They save a lot of time."],
          ["erikSchierboom", "And it's fine to say \"I'm not sure, let me check\"."]
        ]
      },
      {
        category: "programming", track: "ruby", by: "ihid-42",
        title: "Struct vs Data in Ruby 3.2",
        body: "When should I use `Data.define` instead of `Struct.new`?",
        replies: [
          ["dem4ron", <<~MD]
            `Data` objects are immutable and have no setters:

            ```ruby
            Point = Data.define(:x, :y)
            p = Point.new(x: 1, y: 2)
            p.with(x: 3) # => #<data Point x=3, y=2>
            ```

            Use `Data` for value objects, and `Struct` when you need to change fields.
          MD
        ]
      },
      {
        category: "support/accessibility", by: "erikSchierboom",
        title: "Dark mode code theme resets after signing out",
        body: "If I sign out and back in, the editor goes back to the light theme. Is the setting stored per device?",
        replies: [
          ["dem4ron", "It's stored on your account, so it should survive. Could you tell me which browser you use?"]
        ]
      },
      {
        category: "programming", track: "rust", exercise: "collatz-conjecture", by: "bob",
        title: "Iterator chains are hard to debug",
        body: "Long iterator chains in Rust read nicely but I can't see what's happening in the middle. Any tricks?",
        replies: [
          ["alice", "`.inspect(|x| dbg!(x))` between steps prints each value without changing the chain."]
        ]
      },
      {
        category: "off-topic", by: "erikSchierboom",
        title: "48in24 retrospective: what did you learn?",
        body: "48in24 is over. Which exercise taught you the most, and in which language?",
        replies: [
          ["bob", "Zipper in Haskell. I finally understood why people like it."],
          ["alice", "Bowling in Prolog. Hard, but it rewired my brain."]
        ]
      },
      {
        category: "programming", track: "python", by: "alice",
        title: "Why does my Bank Account solution fail the concurrency test?",
        body: <<~MD,
          My deposits look right, but the concurrency test sometimes fails:

          ```python
          def deposit(self, amount):
              self.balance = self.balance + amount
          ```
        MD
        replies: [
          ["erikSchierboom", "Two threads can read the same balance before either writes it. Wrap the update in a `threading.Lock`."],
          ["alice", "Added a lock and it passes every time now."]
        ],
        resolution: 1
      },
      {
        category: "programming", by: "dem4ron",
        title: "Snippets you reuse when mentoring",
        body: "Do you keep a set of explanations you paste often? I'd love to see what others reuse.",
        replies: [
          ["erikSchierboom", "I keep one on guard clauses and one on naming. I always tweak them for the student."]
        ]
      },
      {
        category: "building-exercism", by: "erikSchierboom",
        title: "Moderation tools we need before launch",
        body: "We'll need at least hiding a post, locking a thread and a report button. Anything else?",
        replies: [
          ["dem4ron", "Moving a thread to another category."]
        ]
      },
      {
        category: "programming", track: "ruby", by: "erikSchierboom",
        title: "Frozen string literals: still worth the magic comment?",
        body: "With Ruby 3.4 warning on mutation of literal strings, do you still add `# frozen_string_literal: true`?",
        replies: [
          ["bob", "I still add it. It makes the intent obvious."]
        ]
      },
      {
        category: "support/other", by: "dem4ron",
        title: "CLI download fails behind a corporate proxy",
        body: "`exercism download` times out at work. Does the CLI respect `HTTPS_PROXY`?",
        replies: [
          ["iHiD", "It does. Make sure the variable is exported in the shell where you run the CLI."]
        ]
      },
      {
        category: "building-exercism", by: "alice",
        title: "Hungarian translation: a glossary entry for 'iteration'",
        body: "The glossary has no Hungarian word for 'iteration' yet. Which one do you use when you explain loops?",
        replies: [["dem4ron", "I'd go with 'iteráció', since that is what most textbooks use."]]
      },
      {
        category: "building-exercism", track: "ruby", by: "bob",
        title: "Analyzer comments for Ruby's Two Fer are out of date",
        body: "The analyzer still tells people to use string interpolation for the default name, " \
              "which the exercise no longer asks for.",
        replies: [["erikSchierboom", "Thanks, I'll look at the analyzer's rules for this exercise."]]
      },
      {
        category: "building-exercism", by: "erikSchierboom",
        title: "Proposal: a concept exercise for pattern matching",
        body: "Several tracks have a pattern matching concept but no exercise for it. " \
              "Should we write a shared description in problem-specifications?",
        replies: [
          ["alice", "Yes please. Rust and Python would both use it."],
          ["bob", "A description with test cases would help the Ruby track too."]
        ]
      },
      {
        category: "building-exercism", by: "dem4ron",
        title: "Dark mode contrast on the editor's test panel",
        body: "In dark mode the failing test text is hard to read against the panel's background."
      },
      {
        category: "support/exercises-and-content", track: "go", by: "alice",
        title: "Go test runner shows the wrong line number",
        body: "When a test fails, the Go runner reports a line that is one too low.",
        replies: [["dem4ron", "I can reproduce this with the Hello World exercise."]]
      },
      {
        category: "off-topic", by: "ihid-42",
        title: "Reading other people's solutions: when is it helpful?",
        body: "Is it better to look at community solutions straight after finishing, or wait a few days?",
        replies: [
          ["alice", "Straight after, while the problem is still in your head."]
        ]
      },
      {
        category: "programming", track: "rust", by: "erikSchierboom",
        title: "Property-based testing for Rust exercises",
        body: "Has anyone used `proptest` while solving exercises? It found an overflow in my *Collatz* solution."
      },
      {
        category: "programming", track: "python", by: "dem4ron",
        title: "Walrus operator: readable or too clever?",
        body: "```python\nif (n := len(items)) > 10:\n    print(f\"{n} items is too many\")\n```\n\nDo you use `:=` in your solutions?"
      }
    ]
  end
end
