# Copies a user's avatar from GitHub (or another host) into our own storage,
# in the background, when they sign up or sign in.
class User::CopyExternalAvatar
  include Mandate

  queue_as :default

  initialize_with :user, :url

  def call
    return if user.avatar.attached?
    return if url.blank?

    User::StoreExternalAvatar.(user, url, User::DownloadExternalAvatar.(url))
  end
end
