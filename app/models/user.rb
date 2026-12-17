class User < ApplicationRecord
  extend Mandate::Memoize

  SYSTEM_USER_ID = 1
  GHOST_USER_ID = 720_036
  IHID_USER_ID = 1530
  MIN_REP_TO_MENTOR = 20

  # The image formats we accept for uploaded avatars.
  AVATAR_CONTENT_TYPES = %w[image/png image/jpeg image/gif image/webp].freeze

  include User::Moderation

  enum :flair, {
    founder: 0,
    staff: 1,
    insider: 2,
    lifetime_insider: 3,
    top_oss_contributor: 4,
    moderator: 5,
    supermentor: 6
  }, prefix: "show", suffix: "flair"

  # Include default devise modules. Others available are:
  # :lockable, :timeoutable
  devise :database_authenticatable, :registerable,
    :recoverable, :rememberable,
    :confirmable, :validatable,
    :omniauthable, omniauth_providers: %i[github discord]

  has_many :auth_tokens, dependent: :destroy
  has_one :github_solution_syncer, dependent: :destroy

  has_one :data, dependent: :destroy, class_name: "User::Data", autosave: true
  has_one :bootcamp_data, dependent: :destroy, class_name: "User::BootcampData"
  has_one :profile, dependent: :destroy
  has_one :preferences, dependent: :destroy
  has_one :communication_preferences, dependent: :destroy, inverse_of: :user

  has_many :course_enrollments, dependent: :nullify

  has_many :user_tracks, dependent: :destroy
  has_many :tracks, through: :user_tracks
  has_many :solutions, dependent: :destroy
  has_many :assistant_conversations, class_name: "Solution::AssistantConversation", dependent: :destroy
  has_many :submissions, through: :solutions, dependent: :destroy
  has_many :iterations, through: :solutions

  has_many :solution_mentor_discussions, through: :solutions, source: :mentor_discussions
  has_many :solution_mentor_requests, through: :solutions, source: :mentor_requests

  has_many :activities, class_name: "User::Activity", dependent: :destroy
  has_many :notifications, dependent: :destroy
  has_many :mentor_discussions, foreign_key: :mentor_id,
    inverse_of: :mentor,
    dependent: :destroy,
    class_name: "Mentor::Discussion"
  has_many :mentor_discussion_posts, inverse_of: :author,
    dependent: :destroy,
    class_name: "Mentor::DiscussionPost"
  has_many :mentor_testimonials, foreign_key: :mentor_id,
    inverse_of: :mentor,
    dependent: :destroy,
    class_name: "Mentor::Testimonial"
  has_many :provided_testimonials, foreign_key: :student_id,
    inverse_of: :student,
    dependent: :destroy,
    class_name: "Mentor::Testimonial"

  has_many :mentor_discussion_solutions, through: :mentor_discussions, source: :solution
  has_many :mentor_request_solutions, through: :mentor_requests, source: :solution

  has_many :submission_representations, class_name: "Submission::Representation",
    foreign_key: :mentored_by_id, inverse_of: :mentored_by, dependent: :destroy

  has_many :student_relationships, class_name: "Mentor::StudentRelationship",
    foreign_key: :mentor_id, inverse_of: :mentor, dependent: :destroy
  has_many :mentor_relationships, class_name: "Mentor::StudentRelationship",
    foreign_key: :student_id, inverse_of: :student, dependent: :destroy

  has_many :reputation_tokens, class_name: "User::ReputationToken", dependent: :destroy
  has_many :reputation_periods, class_name: "User::ReputationPeriod", dependent: :destroy

  has_many :acquired_badges, dependent: :destroy
  has_many :badges, through: :acquired_badges
  has_many :revealed_badges, -> { User::AcquiredBadge.revealed }, through: :acquired_badges, source: :badge

  has_many :acquired_trophies, class_name: "UserTrack::AcquiredTrophy", dependent: :destroy
  has_many :trophies, through: :acquired_trophies

  has_many :authorships, class_name: "Exercise::Authorship", dependent: :destroy
  has_many :authored_exercises, through: :authorships, source: :exercise

  has_many :contributorships, class_name: "Exercise::Contributorship", dependent: :destroy
  has_many :contributed_exercises, through: :contributorships, source: :exercise

  has_many :article_authorships, class_name: "Exercise::Article::Authorship", dependent: :destroy
  has_many :authored_articles, through: :article_authorships, source: :article

  has_many :article_contributorships, class_name: "Exercise::Article::Contributorship", dependent: :destroy
  has_many :contributed_articles, through: :article_contributorships, source: :article

  has_many :approach_authorships, class_name: "Exercise::Approach::Authorship", dependent: :destroy
  has_many :authored_approaches, through: :approach_authorships, source: :approach

  has_many :approach_contributorships, class_name: "Exercise::Approach::Contributorship", dependent: :destroy
  has_many :contributed_approaches, through: :approach_contributorships, source: :approach

  has_many :approach_introduction_authorships, class_name: "Exercise::Approach::Introduction::Authorship", dependent: :destroy
  has_many :authored_approach_introduction_exercises, through: :approach_introduction_authorships, source: :exercise
  has_many :approach_introduction_contributorships, class_name: "Exercise::Approach::Introduction::Contributorship",
    dependent: :destroy
  has_many :contributed_approach_introduction_exercises, through: :approach_introduction_contributorships, source: :exercise

  has_many :concept_authorships, class_name: "Concept::Authorship", dependent: :destroy
  has_many :concept_contributorships, class_name: "Concept::Contributorship", dependent: :destroy

  has_many :scratchpad_pages, dependent: :destroy

  has_many :solution_comments, dependent: :destroy, class_name: "Solution::Comment", inverse_of: :author
  has_many :moderation_items, dependent: :destroy
  has_many :moderation_actions, dependent: :destroy
  has_many :moderation_checks, dependent: :destroy
  has_many :reported_moderation_items, class_name: "ModerationItem", foreign_key: :reporter_id, dependent: :nullify,
    inverse_of: :reporter
  has_many :resolved_moderation_items, class_name: "ModerationItem", foreign_key: :resolved_by_id, dependent: :nullify,
    inverse_of: :resolved_by
  has_many :solution_stars, dependent: :destroy, class_name: "Solution::Star"
  has_many :starred_solutions, through: :solution_stars, source: :solution

  has_many :viewed_community_solutions, class_name: "UserTrack::ViewedCommunitySolution", dependent: :destroy
  has_many :viewed_exercise_approaches, class_name: "UserTrack::ViewedExerciseApproach", dependent: :destroy

  has_many :track_mentorships, dependent: :destroy
  has_many :mentored_tracks, through: :track_mentorships, source: :track

  has_many :mentor_locks,
    class_name: "Mentor::RequestLock",
    foreign_key: :locked_by_id,
    inverse_of: :locked_by,
    dependent: :destroy

  has_many :dismissed_introducers, dependent: :destroy

  has_many :subscriptions, class_name: "Payments::Subscription", dependent: :nullify
  has_many :payments, class_name: "Payments::Payment", dependent: :nullify

  has_many :problem_reports, dependent: :destroy

  has_many :github_team_memberships, class_name: "Github::TeamMember", dependent: :destroy

  has_many :challenges, dependent: :destroy

  # Private messages. User::ResetAccount takes the user out of their
  # conversations (Conversation::RemoveUser).
  has_many :conversation_participants, class_name: "Conversation::Participant", dependent: :destroy
  has_many :conversations, through: :conversation_participants
  has_many :watched_videos, class_name: "User::WatchedVideo", dependent: :destroy

  has_many :bootcamp_solutions, dependent: :destroy, class_name: "Bootcamp::Solution"
  has_many :bootcamp_custom_functions, dependent: :destroy, class_name: "Bootcamp::CustomFunction"

  scope :random, -> { order(Arel.sql("RANDOM()")) }

  scope :with_data, -> { joins(:data) }
  scope :insiders, -> { with_data.where(user_data: { insiders_status: %i[active active_lifetime] }) }

  # TODO: Validate presence of name
  validates :handle, presence: true, uniqueness: { case_sensitive: false }, handle_format: true, length: { maximum: 190 }
  validates :name, length: { maximum: 255 }
  validates :email, length: { maximum: 190 }
  validates :pronouns, length: { maximum: 255 }
  validates :location, length: { maximum: 255 }
  validate :avatar_content_type_must_be_allowed

  has_one_attached :avatar do |attachable|
    # convert: :png because resize_to_fill on its own preserves the source
    # format, and satori (in the image generator) cannot decode BMP or SVG.
    attachable.variant :thumb, resize_to_fill: [200, 200], convert: :png
  end

  after_initialize do
    build_data if new_record?
  end

  before_create do
    self.name = self.handle if self.name.blank?
  end

  after_create do
    create_preferences
    create_communication_preferences
  end

  after_create_commit do
    after_confirmation if confirmed?
  end

  # These are checked many times on a page, such as once for each forum
  # category, and method_missing would raise and rescue a NameError each time.
  delegate(*User::Roles.instance_methods, :bootcamp_attendee?, :bootcamp_mentor?, to: :data)

  # If we don't know about this record, maybe the
  # user's data record has it instead?
  def method_missing(name, *args)
    super
  rescue NameError
    raise unless data.respond_to?(name)

    data.send(name, *args)
  end

  def respond_to_missing?(name, *args)
    super || data.respond_to?(name)
  end

  # Don't rely on respond_to_missing? which n+1s a data record
  # https://tenderlovemaking.com/2011/06/28/til-its-ok-to-return-nil-from-to_ary.html
  def to_ary
    nil
  end

  def after_confirmation
    User::Notification::CreateEmailOnly.(self, :joined_exercism)
  end

  def self.for!(param)
    return param if param.is_a?(User)
    return find_by!(id: param) if param.is_a?(Numeric)

    # A nil param (e.g. a signed-out user being passed to UserTrack.for)
    # can never match a row, as handle is never NULL. Raising here gives
    # the same result as the query below without the database round-trip,
    # which is worth many millions of queries a day.
    raise ActiveRecord::RecordNotFound if param.nil?

    find_by!(handle: param)
  end

  def to_param = handle

  delegate :hide_website_adverts?, to: :preferences

  def pronoun_parts
    a = pronouns.to_s.split("/")
    a.size == 3 && a.exclude?('') ? a : nil
  end

  def pronoun_parts=(parts)
    parts = parts.sort_by(&:first).map(&:second) if parts.is_a?(Hash)
    self.pronouns = parts.map(&:strip).join("/")
  end

  def create_auth_token!
    transaction do
      auth_tokens.update_all(active: false)
      auth_tokens.create!(active: true)
    end
  end

  def auth_token
    auth_tokens.active.first.try(&:token)
  end

  def formatted_reputation(*args)
    rep = reputation(*args)
    User::FormatReputation.(rep)
  end

  memoize
  def donated_in_last_35_days?
    payments.where('created_at > ?', Time.current - 35.days).exists?
  end

  memoize
  def current_subscription? = current_subscription.present?

  memoize
  def current_subscription = subscriptions.where(status: %i[active overdue]).last

  memoize
  def total_subscription_donations_in_dollars
    payments.subscription.sum(:amount_in_cents) / BigDecimal(100)
  end

  memoize
  def total_one_off_donations_in_dollars = total_donated_in_dollars - total_subscription_donations_in_dollars

  memoize
  def total_donated_in_dollars = total_donated_in_cents / BigDecimal(100)

  # Reads the denormalised user_tracks.reputation column rather than summing
  # the tokens live. Returns 0 for a track the user hasn't joined - which is
  # also the answer for anyone who has never earned reputation on that track.
  def reputation_for_track(track)
    UserTrack.where(user_id: id, track:).pick(:reputation).to_i
  end

  def joined_track?(track)
    !UserTrack.for(self, track).external?
  end

  def unrevealed_badges
    acquired_badges.unrevealed.joins(:badge)
  end

  def has_badge?(slug)
    badge = Badge.find_by_slug!(slug) # rubocop:disable Rails/DynamicFindBy
    acquired_badges.where(badge_id: badge.id).exists?
  end

  def featured_badges
    revealed_badges.ordered_by_rarity.limit(5)
  end

  def recently_used_cli?
    solutions.where('downloaded_at >= ?', Time.current - 30.days).exists?
  end

  # TODO: Remove this if there have not been any sentry errors
  def may_view_solution?(solution)
    begin
      raise "User#may_view_solution? is deprecated"
    rescue StandardError => e
      Sentry.capture_exception(e)
    end

    solution.viewable_by?(self)
  end

  # Don't memoize this as it can change when someone uploads their photo
  def avatar_url
    "#{Exercism.config.website_avatars_host}/#{id}/#{version}"
  end

  def has_avatar?
    avatar.attached? || self[:avatar_url].present?
  end

  def may_receive_emails?
    return false if disabled?
    return false if email.ends_with?("users.noreply.github.com")
    return false if email_status_invalid?
    return false if system?
    return false if ghost?

    true
  end

  # TODO
  def languages_spoken
    %w[english spanish]
  end

  def self.system_user = find(SYSTEM_USER_ID)

  def system? = id == SYSTEM_USER_ID
  def ghost? = id == GHOST_USER_ID

  def dismiss_introducer!(slug)
    dismissed_introducers.create_or_find_by!(slug:)
  end

  def introducer_dismissed?(slug)
    dismissed_introducers.where(slug:).exists?
  end

  def send_devise_notification(notification, *args)
    devise_mailer.send(notification, self, *args).deliver_later
  end

  memoize
  def profile? = profile.present?
  def may_create_profile? = reputation >= User::Profile::MIN_REPUTATION

  def confirmed? = super && !disabled? && !blocked?
  def blocked? = User::BlockDomain.blocked?(user: self)

  def github_auth? = uid.present?
  def captcha_required? = !github_auth? && Time.current - created_at < 2.days

  def flair = super&.to_sym
  def flairs = super.map(&:to_sym)

  def automator?(track = nil)
    return true if maintainer_admin?

    tms = track_mentorships.automator
    tms = tms.where(track:) if track
    tms.exists?
  end

  def watched_video?(video_provider, video_id)
    watched_videos.where(
      video_provider:, video_id:
    ).exists?
  end

  private
  # Only check a newly attached avatar, so that existing users with an avatar
  # in another format can still save the rest of their record.
  def avatar_content_type_must_be_allowed
    return unless attachment_changes.key?('avatar')
    return unless avatar.attached?
    return if AVATAR_CONTENT_TYPES.include?(avatar.content_type)

    errors.add(:avatar, "must be a PNG, JPEG, GIF or WebP image")
  end
end
