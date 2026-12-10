module ReactComponents
  module Settings
    class PhotoForm < ReactComponent
      def to_s
        super("settings-photo-form", {
          user: {
            avatar_url: current_user.avatar_url,
            has_avatar: current_user.has_avatar?,
            handle: current_user.handle,
            flair: current_user.flair
          },
          flairs: current_user.flairs,
          links: {
            update: Exercism::Routes.api_user_url,
            delete: Exercism::Routes.api_user_profile_photo_url,
            insiders: Exercism::Routes.insiders_path
          }
        })
      end
    end
  end
end
