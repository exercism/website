module ViewComponents
  module Admin
    # The sidebar of the admin section. It lists every page the current user
    # can see, grouped by the access level each page needs. The front page of
    # /admin shows the same groups as cards, using .groups_for.
    class Nav < ViewComponent
      Item = Struct.new(:title, :description, :icon, :path, :controllers, :visible, :external, :counter, keyword_init: true) do
        def url = path.is_a?(Symbol) ? Exercism::Routes.send(path) : path
        def visible_to?(user) = visible.nil? || visible.(user)
        def selected?(controller_path) = controllers.include?(controller_path)
        # The number of things to do, shown as a badge. Items without a count return 0.
        def open_count = counter ? counter.() : 0
      end

      Group = Struct.new(:title, :level, :items, keyword_init: true) do
        def visible_to?(user) = user.public_send("#{level}?")
      end

      GROUPS = [
        Group.new(
          title: "Admin",
          level: :admin,
          items: [
            Item.new(
              title: "Users", icon: "user-group", path: :admin_users_path, controllers: %w[admin/users],
              description: "Look up a user by their email address."
            ),
            Item.new(
              title: "Roles", icon: "staff-team", path: :admin_roles_path, controllers: %w[admin/roles],
              description: "See who has each role, and give or take away roles."
            ),
            Item.new(
              title: "Partners", icon: "supporters", path: :admin_partners_path,
              controllers: %w[admin/partners admin/adverts admin/perks],
              description: "Manage partners, and their adverts and perks."
            ),
            Item.new(
              title: "Mailshots", icon: "envelope", path: :admin_mailshots_path, controllers: %w[admin/mailshots],
              description: "Write emails and send them to groups of users.",
              # The same rule as ApplicationController#ensure_iHiD!
              visible: ->(user) { Rails.env.development? || user.id == User::IHID_USER_ID }
            ),
            Item.new(
              title: "Site settings", icon: "settings", path: :edit_admin_site_settings_path,
              controllers: %w[admin/site_settings],
              description: "Show the maintenance banner to signed-in users."
            ),
            Item.new(
              title: "Sidekiq", icon: "queue", path: "/sidekiq", controllers: [], external: true,
              description: "Watch the background job queues. This opens Sidekiq's own dashboard."
            )
          ]
        ),
        Group.new(
          title: "Moderation",
          level: :moderator,
          items: [
            Item.new(
              title: "Users to check", icon: "lock", path: :moderation_review_users_path,
              controllers: %w[moderation/review_users],
              counter: -> { Moderation::CountUsersToCheck.() },
              description: "Decide on users in purgatory and other users flagged for review."
            ),
            Item.new(
              title: "Posts to check", icon: "comment", path: :moderation_review_posts_path,
              controllers: %w[moderation/review_posts],
              counter: -> { Moderation::CountPostsToCheck.() },
              description: "Approve or reject posts that were flagged or reported."
            ),
            Item.new(
              title: "Naughty Users", icon: "user-group", path: :moderation_users_path,
              controllers: %w[moderation/users],
              description: "Approve or disable a user, reverse earlier decisions, and see who did what."
            ),
            Item.new(
              title: "Blocked domains", icon: "warning", path: :moderation_blocked_domains_path,
              controllers: %w[moderation/blocked_domains],
              description: "Block email domains from signing in and donating."
            )
          ]
        ),
        Group.new(
          title: "Maintainer admin",
          level: :maintainer_admin,
          items: [
            Item.new(
              title: "Add a track", icon: "plus-circle", path: :new_admin_track_path, controllers: %w[admin/tracks],
              description: "Add a new track to the website from its GitHub repo."
            ),
            Item.new(
              title: "Community videos", icon: "community-video", path: :admin_community_videos_path,
              controllers: %w[admin/community_videos],
              description: "Review videos submitted by the community."
            ),
            Item.new(
              title: "Streaming events", icon: "video", path: :admin_streaming_events_path,
              controllers: %w[admin/streaming_events],
              description: "Schedule and feature live streams."
            ),
            Item.new(
              title: "Submissions", icon: "test-runner", path: :admin_submissions_path, controllers: %w[admin/submissions],
              description: "Watch the latest submissions and their tooling runs."
            )
          ]
        ),
        Group.new(
          title: "Maintenance",
          level: :maintainer,
          items: [
            Item.new(
              title: "Site updates", icon: "updates", path: :admin_site_updates_path, controllers: %w[admin/site_updates],
              description: "Post updates that appear on track pages."
            ),
            Item.new(
              title: "Track maintainers", icon: "maintaining", path: :admin_track_maintainers_path,
              controllers: %w[admin/track_maintainers],
              description: "See who maintains each track, and who could."
            ),
            Item.new(
              title: "Track categories", icon: "tracks", path: :admin_track_categories_path,
              controllers: %w[admin/track_categories],
              description: "See whether each track is maintained."
            ),
            Item.new(
              title: "Experimental editor", icon: "editor", path: :admin_experimental_editors_path,
              controllers: %w[admin/experimental_editors],
              description: "Try the editor with experimental features turned on."
            )
          ]
        )
      ].freeze

      # Returns [group, items] pairs for the groups the user can see,
      # with only the items the user can see.
      def self.groups_for(user)
        return [] unless user

        GROUPS.filter_map do |group|
          next unless group.visible_to?(user)

          items = group.items.select { |item| item.visible_to?(user) }
          [group, items] if items.any?
        end
      end

      initialize_with :controller_path

      def to_s
        groups = self.class.groups_for(current_user)
        return "" if groups.empty?

        tag.nav(class: "c-admin-nav", "aria-label": "Admin") do
          safe_join([overview_link, *groups.map { |group, items| group_html(group, items) }])
        end
      end

      private
      def overview_link
        link_html("Overview", "dashboard", Exercism::Routes.admin_root_path, controller_path == "admin/dashboard")
      end

      def group_html(group, items)
        tag.section(class: "group") do
          tag.h2(group.title) +
            tag.ul do
              safe_join(items.map { |item| tag.li(item_link(item)) })
            end
        end
      end

      def item_link(item)
        link_html(item.title, item.icon, item.url, item.selected?(controller_path), external: item.external, count: item.open_count)
      end

      def count_badge(count)
        return "".html_safe unless count.positive?

        tag.span(number_with_delimiter(count), class: "count", "aria-label": "#{count} to do")
      end

      def link_html(title, icon_name, url, selected, external: false, count: 0)
        link_to(
          url,
          class: ("selected" if selected),
          "aria-current": ("page" if selected),
          data: (external ? { turbo: false } : {})
        ) do
          graphical_icon(icon_name) + tag.span(title) + count_badge(count)
        end
      end
    end
  end
end
