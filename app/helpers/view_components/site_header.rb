module ViewComponents
  class SiteHeader < ViewComponent
    include ViewComponents::NavHelpers::All
    # include ViewComponents::ThemeToggleButton

    delegate :namespace_name, :controller_name, :javascript_track?,
      to: :view_context

    def to_s
      decorated_cached_html
    end

    # The switcher's links are per-path, and the signed-out header is cached
    # for a day, so it is substituted in per request the same way the session
    # path is.
    LANGUAGE_SWITCHER_SLOT = "<!--language-switcher-->".freeze

    def decorated_cached_html
      return cached_html if user_signed_in?

      raw cached_html.gsub(
        Exercism::Routes.new_user_session_path,
        User::GenerateNewSessionPath.(request, controller)
      ).gsub(LANGUAGE_SWITCHER_SLOT) { render(ViewComponents::LanguageSwitcher.new) }
    end

    def cached_html
      return html if user_signed_in?

      # Cache the header for signed-out users to improve performance
      cache_key = "site-header-6/#{TranslationRepo.cache_key}/#{Site::Settings.forum_enabled?}"
      Rails.cache.fetch(cache_key, expires_in: 1.day) do
        html
      end
    end

    def html
      tag.header(id: "site-header") do
        announcement_bar +
          tag.div(class: "lg-container container") do
            logo + docs_nav + contextual_section
          end
      end
    end

    def announcement_bar
      return jiki_announcement_bar unless user_signed_in?
      return maintenance_announcement_bar if Site::Settings.maintenance_banner_enabled?
      return jiki_announcement_bar if current_user.junior?

      return tag.span("") if current_user.current_subscription
      return tag.span("") if current_user.donated_in_last_35_days?

      link_to(Exercism::Routes.insiders_path, class: "announcement-bar md:block hidden") do
        tag.div(class: "lg-container") do
          tag.span("👋", class: 'emoji me-6') +
            tag.span(I18n.t("components.site_header.announcement_bar.donation_ask")) +
            tag.strong(I18n.t("components.site_header.announcement_bar.donation_ask_link_text"))
        end
      end
    end

    def maintenance_announcement_bar
      tag.div(class: "announcement-bar md:block hidden") do
        tag.div(class: "lg-container") do
          tag.span("⚠️", class: 'emoji me-6') +
            tag.span(I18n.t("components.site_header.announcement_bar.maintenance",
              count: Site::Settings.maintenance_banner_minutes))
        end
      end
    end

    def jiki_announcement_bar
      link_to(Jiki.url(medium: "announcement_bar"), class: "announcement-bar md:block hidden") do
        tag.div(class: "lg-container") do
          tag.span("👋", class: 'emoji me-6') +
            tag.span(I18n.t("components.site_header.announcement_bar.jiki")) +
            tag.strong(I18n.t("components.site_header.announcement_bar.jiki_link_text"))
        end
      end
    end

    def logo
      link_to Exercism::Routes.root_path, class: "exercism-link xl:block", "data-turbo-frame": "tf-main" do
        # The name alone, or the face alone where there is no room for the name.
        safe_join([
                    icon("exercism-text", "Exercism", css_class: "wordmark"),
                    icon("exercism-with-logo-black", "Exercism", css_class: "face")
                  ])
      end
    end

    def contextual_section
      user_signed_in? ? signed_in_section : signed_out_section
    end

    def signed_in_section
      signed_in_nav +
        tag.div(class: "user-section") do
          safe_join(
            [
              ReactComponents::Common::ThemeToggleButton.new(user: current_user).to_s,
              new_testimonial_icon,
              new_badge_icon,
              ReactComponents::Dropdowns::Notifications.new(view_context.unread_notifications_count).to_s,
              render(ReactComponents::Dropdowns::Reputation.new(current_user)),
              render(ViewComponents::UserMenu.new)
            ]
          )
        end
    end

    def signed_in_nav
      tag.nav(class: 'signed-in', role: 'navigation') do
        tag.ul do
          safe_join(
            [
              generic_nav(I18n.t("components.site_header.nav.learn"), section: "learn", submenu: LEARN_SUBMENU,
                path: Exercism::Routes.tracks_path,
                has_view: true),
              generic_nav(I18n.t("components.site_header.nav.discover"), section: "discover", submenu: discover_submenu,
                path: Exercism::Routes.community_path, offset: 20),
              generic_nav(I18n.t("components.site_header.nav.contribute"), section: "contribute", submenu: CONTRIBUTE_SUBMENU,
                path: Exercism::Routes.contributing_root_path, offset: 20),
              generic_nav(I18n.t("components.site_header.nav.more"), section: "more", submenu: MORE_SUBMENU, offset: 0),
              generic_nav(I18n.t("components.site_header.nav.insiders"), section: "insiders",
                path: Exercism::Routes.insiders_path, offset: 150,
                has_view: true, view: (current_user&.insider? ? nil : :insiders),
                css_class: "insiders")
            ]
          )
        end
      end
    end

    def si_nav_li(title, _icon_name, url, selected)
      attrs = selected ? { class: "selected", "aria-current": "page" } : {}
      tag.li attrs do
        elems = [tag.span(title)]
        # if new
        #   elems << (tag.div(class: 'ms-8 text-warning bg-lightOrange px-8 py-6 rounded-100 font-semibold text-[13px] flex items-center') do # rubocop:disable Layout/LineLength
        #     graphical_icon('sparkle', css_class: '!filter-warning !w-[12px] !h-[12px] !me-4 !block') +
        #     tag.span("New")
        #   end)
        # end
        link_to(safe_join(elems), url, "data-turbo-frame": "tf-main", class: 'relative')
      end
    end

    def signed_out_section
      safe_join(
        [
          signed_out_nav,
          tag.div(class: "auth-buttons") do
            raw(LANGUAGE_SWITCHER_SLOT) +
              link_to(I18n.t("components.site_header.auth_buttons.sign_up"), Exercism::Routes.new_user_registration_path,
                class: "btn-primary btn-xs", rel: "nofollow") +
              link_to(I18n.t("components.site_header.auth_buttons.log_in"), Exercism::Routes.new_user_session_path,
                class: "btn-secondary btn-xs", rel: "nofollow")
          end,
          explore_dropdown
        ]
      )
    end

    def explore_dropdown
      button = {
        label: I18n.t("components.site_header.explore_menu.button_label"),
        className: "explore-menu",
        extraClassNames: %w[btn-xs btn-enhanced],
        html: safe_join([graphical_icon("hamburger"), tag.span(I18n.t("components.site_header.explore_menu.button_text"))])
      }
      items = [
        { html: link_to(I18n.t("components.site_header.explore_menu.home"), Exercism::Routes.root_path,
          "data-turbo-frame": "tf-main"), className: "opt site-link" },
        { html: link_to(I18n.t("components.site_header.explore_menu.language_tracks"), Exercism::Routes.tracks_path,
          "data-turbo-frame": "tf-main"), className: "opt site-link" },
        { html: link_to(I18n.t("components.site_header.explore_menu.community"), Exercism::Routes.community_path,
          "data-turbo-frame": "tf-main"), className: "opt site-link" },
        { html: link_to(I18n.t("components.site_header.explore_menu.mentoring"), Exercism::Routes.mentoring_path,
          "data-turbo-frame": "tf-main"), className: "opt site-link" },
        { html: link_to(I18n.t("components.site_header.explore_menu.insiders"), Exercism::Routes.insiders_path,
          "data-turbo-frame": "tf-main"), className: "opt site-link" },
        { html: link_to(I18n.t("components.site_header.explore_menu.donate"), Exercism::Routes.donate_path,
          "data-turbo-frame": "tf-main"), className: "opt site-link donate" }
      ]
      render(ReactComponents::Dropdowns::Dropdown.new(menu_button: button, menu_items: items))
    end

    def signed_out_nav
      tag.nav(role: 'navigation') do
        tag.ul do
          safe_join(
            [
              generic_nav(I18n.t("components.site_header.nav.learn"), section: "learn", submenu: LEARN_SUBMENU,
                path: Exercism::Routes.tracks_path),
              generic_nav(I18n.t("components.site_header.nav.discover"), section: "discover", submenu: discover_submenu,
                path: Exercism::Routes.community_path, offset: 20),
              generic_nav(I18n.t("components.site_header.nav.contribute"), section: "contribute", submenu: CONTRIBUTE_SUBMENU,
                path: Exercism::Routes.contributing_root_path, offset: 20),
              generic_nav(I18n.t("components.site_header.nav.more"), section: "more", submenu: MORE_SUBMENU, offset: 0)
            ]
          )
        end
      end
    end

    # Until the forum opens, everyone but admins is sent to the old forum on
    # Discourse.
    def discover_submenu
      return DISCOVER_SUBMENU if ::Forum.available_to?(current_user)

      DISCOVER_SUBMENU.map do |item|
        item[:view] == :forum ? item.merge(path: "https://forum.exercism.org", external: true) : item
      end
    end

    def docs_nav
      tag.div class: "docs-search" do
        tag.div class: "c-search-bar" do
          tag.input class: "--search", placeholder: I18n.t("components.site_header.docs_search.placeholder")
        end
      end
    end

    def new_testimonial_icon
      # TODO: (Optional) Add test coverage
      return nil unless current_user.has_unrevealed_testimonials?

      link_to('', Exercism::Routes.mentoring_testimonials_path, class: 'new-testimonial')
    end

    def new_badge_icon
      # TODO: (Optional) Add test coverage
      return nil unless current_user.has_unrevealed_badges?

      link_to('', Exercism::Routes.badges_journey_path(anchor: "journey-content"), class: 'new-badge')
    end

    private
    def cache_key
      Cache::KeyForHeader.(current_user)
    end
  end
end
