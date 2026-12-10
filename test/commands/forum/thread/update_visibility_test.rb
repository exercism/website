require "test_helper"

class Forum::Thread::UpdateVisibilityTest < ActiveSupport::TestCase
  AUTHOR_STATES = %i[none approved purgatory_before purgatory_after purgatory_unrecorded disabled].freeze
  OPENING_STATES = [*Forum::Post.moderation_statuses.keys.map(&:to_sym) - %i[rejected], :cleared, :missing].freeze
  REPLY_STATES = %i[
    none by_author visible_by_other waiting_by_other safe_by_other flagged_by_other
    by_other_in_purgatory by_other_disabled
  ].freeze

  test "the flag matches the rule it replaced, for every moderation case" do
    create :user, :system
    threads = build_every_case

    expected = threads.to_h { |thread| [thread.id, !OldRule.unlisted_ids.include?(thread.id)] }
    assert_includes expected.values, true
    assert_includes expected.values, false

    [true, false].each do |start|
      Forum::Thread.where(id: threads).update_all(visible: start)
      threads.each { |thread| Forum::Thread::UpdateVisibility.(thread.reload) }
      assert_equal expected, Forum::Thread.where(id: threads).pluck(:id, :visible).to_h, "one at a time, from #{start}"

      Forum::Thread.where(id: threads).update_all(visible: start)
      Forum::Thread::UpdateVisibilities.(Forum::Thread.where(id: threads))
      assert_equal expected, Forum::Thread.where(id: threads).pluck(:id, :visible).to_h, "all at once, from #{start}"
    end
  end

  # Anyone who can open a thread has it in their lists, so both match the old
  # rule's lists.
  test "the lists and who can open a thread are the same as with the rule the flag replaced" do
    create :user, :system
    threads = build_every_case
    Forum::Thread::UpdateVisibilities.(Forum::Thread.where(id: threads))
    member = create :user
    moderator = create :user, roles: [:moderator]
    author = threads.first.user

    [nil, member, author, moderator].each do |viewer|
      listed = OldRule.listed_for(viewer).ids
      assert_equal listed.sort, Forum::Thread.listed_for(viewer).ids.sort
      assert_equal listed.sort, Forum::Thread.visible_to(viewer).ids.sort
      threads.each do |thread|
        assert_equal listed.include?(thread.id), Forum::Thread.find(thread.id).visible_to?(viewer)
      end
    end
    assert_equal OldRule.listed.ids.sort, Forum::Thread.listed.ids.sort
  end

  test "a known answer is stored without looking at the thread's posts" do
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user, moderation_status: :flagged
    refute thread.reload.visible

    assert_no_queries_matching(/forum_posts|users/) do
      Forum::Thread::UpdateVisibility.(thread, visibility: true)
    end
    assert thread.reload.visible
  end

  test "a thread with nothing held is visible without looking at its replies" do
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user
    thread.update_column(:visible, false)

    assert_no_queries_matching(/number > 1|number" != /) do
      Forum::Thread::UpdateVisibility.(thread.reload)
    end
    assert thread.reload.visible
  end

  test "it writes only when the answer changes" do
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user

    assert_no_queries_matching(/UPDATE "forum_threads"/) do
      Forum::Thread::UpdateVisibility.(thread.reload)
    end
    assert_equal 0, Forum::Thread::UpdateVisibilities.(Forum::Thread.where(id: thread.id))
  end

  private
  # Every combination of the author's state, the opening post's state and a
  # reply, each in its own thread.
  def build_every_case
    AUTHOR_STATES.product(OPENING_STATES, REPLY_STATES).map do |author_state, opening_state, reply_state|
      thread = create :forum_thread, user: author_in(author_state), created_at: 1.day.ago
      record_purgatory!(thread, author_state)
      add_opening_post!(thread, opening_state)
      add_reply!(thread, reply_state)
      thread
    end
  end

  def author_in(state)
    status = state.to_s.start_with?("purgatory") ? :purgatory : state
    create :user, moderation_status: status
  end

  def record_purgatory!(thread, state)
    went_in = { purgatory_before: 2.days.ago, purgatory_after: 1.hour.ago }[state]
    return unless went_in

    ModerationAction.create!(actor: User.system_user, user: thread.user, action: "purgatory", created_at: went_in)
  end

  def add_opening_post!(thread, state)
    return if state == :missing

    post = create :forum_post, thread:, user: thread.user, number: 1
    if state == :cleared
      post.update_columns(content_markdown: "", content_html: "", deleted_at: Time.current, moderation_status: :skipped)
    else
      post.update_column(:moderation_status, Forum::Post.moderation_statuses[state])
    end
  end

  def add_reply!(thread, state)
    case state
    when :none then nil
    when :by_author then create :forum_post, thread:, user: thread.user
    when :visible_by_other then create(:forum_post, thread:)
    when :waiting_by_other then create :forum_post, thread:, moderation_status: :unchecked_presume_unsafe
    when :safe_by_other then create :forum_post, thread:, moderation_status: :unchecked_presume_safe
    when :flagged_by_other then create :forum_post, thread:, moderation_status: :flagged
    when :by_other_in_purgatory then create :forum_post, thread:, user: create(:user, moderation_status: :purgatory)
    when :by_other_disabled then create :forum_post, thread:, user: create(:user, moderation_status: :disabled)
    end
  end

  def assert_no_queries_matching(pattern, &)
    queries = []
    callback = ->(*, payload) { queries << payload[:sql] }
    ActiveSupport::Notifications.subscribed(callback, "sql.active_record", &)
    assert_empty queries.grep(pattern)
  end

  # The rule that lists, searches and counts worked out for every thread before
  # the flag, as it was written then.
  module OldRule
    def self.visible_to(user)
      threads = Forum::Thread.where(category: Forum::Category.visible_to(user))
      return threads if Forum.moderator?(user)

      threads.where(*unless_own_sql(hidden_from_others_sql, user))
    end

    def self.listed_for(user)
      threads = visible_to(user)
      return threads if Forum.moderator?(user)

      threads.where(*unless_own_sql(unlisted_sql, user))
    end

    def self.listed = Forum::Thread.where("NOT (#{unlisted_sql})")
    def self.unlisted_ids = Forum::Thread.where(unlisted_sql).ids

    def self.hidden_from_others_sql = "forum_threads.id IN (#{moderated_threads_sql(hidden_condition_sql('moderated'))})"
    def self.unlisted_sql = "forum_threads.id IN (#{moderated_threads_sql(unlisted_condition_sql('moderated'))})"

    def self.moderated_threads_sql(condition)
      Forum::Thread.sanitize_sql_array([<<~SQL.squish, *moderation_sql_values])
        SELECT moderated.id FROM forum_threads moderated
        WHERE moderated.id IN (
          SELECT authored.id FROM forum_threads authored
          INNER JOIN users moderated_authors ON moderated_authors.id = authored.user_id
          WHERE moderated_authors.moderation_status IN (:purgatory, :disabled)
          UNION ALL
          SELECT checked_posts.thread_id FROM forum_posts checked_posts
          WHERE checked_posts.number = 1 AND checked_posts.moderation_status IN (:awaiting_check, :flagged)
        ) AND (#{condition})
      SQL
    end

    def self.hidden_condition_sql(threads)
      Forum::Thread.sanitize_sql_array([<<~SQL.squish, *moderation_sql_values])
        ((EXISTS (
          SELECT 1 FROM users authors
          WHERE authors.id = #{threads}.user_id AND authors.moderation_status = :disabled
        ) OR EXISTS (
          SELECT 1 FROM forum_posts first_posts
          WHERE first_posts.thread_id = #{threads}.id AND first_posts.number = 1
            AND first_posts.moderation_status IN (:awaiting_check)
        ) OR EXISTS (
          SELECT 1 FROM users authors
          WHERE authors.id = #{threads}.user_id
            AND authors.moderation_status = :purgatory AND #{threads}.created_at >= #{purgatory_started_sql}
        )) AND NOT (#{shown_replies_by_others_sql(threads)}))
      SQL
    end

    def self.unlisted_condition_sql(threads)
      Forum::Thread.sanitize_sql_array([<<~SQL.squish, *moderation_sql_values])
        (#{hidden_condition_sql(threads)}) OR (EXISTS (
          SELECT 1 FROM forum_posts first_posts
          WHERE first_posts.thread_id = #{threads}.id AND first_posts.number = 1
            AND first_posts.moderation_status = :flagged
        ) AND NOT (#{shown_replies_by_others_sql(threads)}))
      SQL
    end

    def self.shown_replies_by_others_sql(threads)
      Forum::Thread.sanitize_sql_array([<<~SQL.squish, *moderation_sql_values])
        EXISTS (
          SELECT 1 FROM forum_posts replies
          WHERE replies.thread_id = #{threads}.id AND replies.number > 1
            AND replies.user_id <> #{threads}.user_id
            AND replies.moderation_status IN (:visible)
            AND NOT EXISTS (
              SELECT 1 FROM users reply_authors
              WHERE reply_authors.id = replies.user_id AND reply_authors.moderation_status IN (:purgatory, :disabled)
            )
        )
      SQL
    end

    def self.purgatory_started_sql
      <<~SQL.squish
        COALESCE((
          SELECT MAX(moderation_actions.created_at) FROM moderation_actions
          WHERE moderation_actions.user_id = authors.id AND moderation_actions.action = 'purgatory'
        ), '-infinity')
      SQL
    end

    def self.moderation_sql_values
      [{
        awaiting_check: Forum::Post::AWAITING_CHECK_STATUSES.map { |status| Forum::Post.moderation_statuses[status] },
        flagged: Forum::Post.moderation_statuses[:flagged],
        visible: Moderatable::VISIBLE_STATUSES.map { |status| Forum::Post.moderation_statuses[status] },
        disabled: User.moderation_statuses[:disabled],
        purgatory: User.moderation_statuses[:purgatory]
      }]
    end

    def self.unless_own_sql(sql, user)
      return ["NOT (#{sql})"] if user.nil?

      ["NOT (#{sql}) OR forum_threads.user_id = ?", user.id]
    end
  end
end
