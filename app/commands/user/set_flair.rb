class User::SetFlair
  include Mandate

  initialize_with :user, :requested_flair

  # Returns whether it saved: callers branch rather than rescue.
  def call
    return false unless user.flairs.include?(flair)

    user.update!(flair:)
    true
  end

  private
  def flair = requested_flair.to_s.to_sym
end
