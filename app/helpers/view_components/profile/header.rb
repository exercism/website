module ViewComponents
  module Profile
    class Header < ViewComponent
      initialize_with :user, :profile, :selected_tab

      def to_s
        render "profiles/header",
          user:,
          profile:,
          selected_tab:,
          num_revealed_badges: user.revealed_badges.count
      end
    end
  end
end
