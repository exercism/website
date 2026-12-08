module ViewComponents
  module Profile
    class Header < ViewComponent
      initialize_with :user, :profile, :selected_tab

      def to_s
        render "profiles/header",
          user:,
          profile:,
          selected_tab:,
          top_three_tracks:,
          num_revealed_badges: user.revealed_badges.count
      end

      def top_three_tracks
        track_ids = User::ReputationPeriod.where(
          user: @user,
          period: :forever,
          about: :track,
          category: :any
        ).order(reputation: :desc).limit(3).pluck(:track_id)

        ::Track.active.where(id: track_ids).sort_by { |t| track_ids.index(t.id) }
      end
    end
  end
end
