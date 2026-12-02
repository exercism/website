class User::RetrieveDisabledUsers
  include Mandate

  DEFAULT_PER = 50

  initialize_with page: 1, per: DEFAULT_PER

  def call
    User.where.not(disabled_at: nil).order(disabled_at: :desc, id: :desc).page(page).per(per)
  end
end
