class User::RetrieveRestrictedUsers
  include Mandate

  DEFAULT_PER = 50

  initialize_with page: 1, per: DEFAULT_PER

  def call
    User.where.not(disabled_at: nil).or(User.where.not(shadow_banned_at: nil)).
      order(Arel.sql("GREATEST(COALESCE(disabled_at, '1970-01-01'), COALESCE(shadow_banned_at, '1970-01-01')) DESC"), id: :desc).
      page(page).per(per)
  end
end
