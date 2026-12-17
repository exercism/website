class User::Data < ApplicationRecord
  include User::Roles
  serialize :translator_locales, coder: JSONWithIndifferentAccess

  scope :donors, -> { where.not(first_donated_at: nil) }
  scope :public_supporter, -> { donors.where(show_on_supporters_page: true) }
  scope :translators, -> { where.not(translator_locales: [nil, "", "[]", "{}"]) }

  belongs_to :user
  belongs_to :sign_up_track, class_name: "Track", optional: true

  validates :vimrc, length: { maximum: 10_000 }

  enum :insiders_status, {
    unset: 0,
    ineligible: 1,
    eligible: 2,
    eligible_lifetime: 3,
    active: 4,
    active_lifetime: 5
  }, prefix: true

  enum :email_status, {
    unverified: 0,
    verified: 1,
    invalid: 2
  }, prefix: true

  enum :seniority, {
    absolute_beginner: 0,
    beginner: 1,
    junior: 2,
    mid: 3,
    senior: 4
  }, suffix: true

  def insiders_status = super.to_sym
  def insider? = insiders_status_active? || insiders_status_active_lifetime?
  def lifetime_insider? = insiders_status_active_lifetime?
  def donated? = first_donated_at.present?
  def onboarded? = accepted_privacy_policy_at.present? && accepted_terms_at.present?
  def email_status = super.to_sym
  def seniority = super&.to_sym
  def junior? = seniority == :absolute_beginner || seniority == :beginner

  %w[
    has_unrevealed_testimonials?
    has_unrevealed_badges?
    has_unseen_reputation_tokens?
    num_students_mentored
    num_solutions_mentored
    num_testimonials
    num_published_testimonials
    num_published_solutions
    mentor_satisfaction_percentage
  ].each do |meth|
    define_method meth do
      return self.cache[meth] if self.cache.key?(meth)

      # This returns the new value
      User::ResetCache.(user, meth)
    end
  end
  def cache = super || (self.cache = {})
end
