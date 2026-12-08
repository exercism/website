module ViewComponents
  module Profile
    # The pill on a profile (and its share image) that names the user's flair.
    # It uses the same icon as ViewComponents::HandleWithFlair.
    class FlairTag < ViewComponent
      initialize_with :flair

      def self.title(flair)
        key = flair.to_sym == :founder ? :exercism_founder : flair
        I18n.t("profiles.header.tags.#{key}")
      end

      def to_s
        return if flair.blank?

        tag.div(class: "tag #{flair}") do
          safe_join([
                      graphical_icon(ViewComponents::HandleWithFlair::ICONS[flair.to_sym]),
                      tag.div(self.class.title(flair), class: "title")
                    ])
        end
      end
    end
  end
end
