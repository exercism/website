module ImagesHelper
  # The React UserAvatar reads the same file, so both show the same icons.
  FLAIR_ICONS = JSON.parse(Rails.root.join("config", "flairs.json").read).symbolize_keys.freeze

  def avatar(user, alt: nil, css_class: 'c-avatar', extra_css_class: nil, flair: true)
    tag.div(
      class: [css_class, extra_css_class, (avatar_flair_class(user) if flair)].compact.join(" "),
      style: "background-image:url(\"#{user.avatar_url}\")"
    ) do
      safe_join([
                  image_tag(user.avatar_url, alt: (alt || I18n.t("helpers.images.avatar_alt", handle: user.handle)).to_s,
                    class: "sr-only"),
                  (avatar_flair(user) if flair)
                ])
    end
  end

  def avatar_link(user, css_class: nil, flair: true, **kwargs)
    link_to(
      profile_path(user),
      kwargs.merge(
        class: ['c-avatar', css_class, (avatar_flair_class(user) if flair)].compact.join(" "),
        style: "background-image:url(\"#{user.avatar_url}\")",
        "aria-title": I18n.t("helpers.images.profile_link_title", handle: user.handle)
      )
    ) do
      safe_join([
                  image_tag(user.avatar_url, alt: I18n.t("helpers.images.avatar_alt", handle: user.handle), class: "sr-only"),
                  (avatar_flair(user) if flair)
                ])
    end
  end

  # The badge on the avatar's edge that shows the user's flair.
  # CSS hides it on avatars under 32px and in rows of overlapping faces.
  def avatar_flair(user)
    return if user.flair.blank?

    title = I18n.t("helpers.images.flair.#{user.flair}")
    tag.span(class: "c-avatar-flair") do
      icon(FLAIR_ICONS[user.flair], I18n.t("helpers.images.flair.alt", title:), title:)
    end
  end

  def avatar_flair_class(user) = ("has-avatar-flair" if user.flair.present?)

  def key_feature_icon_url(feature)
    "#{Exercism.config.website_icons_host}/key-features/#{feature}.svg"
  end

  # Use as follows:
  # srcset_tag "screenshots/landing-page-exercise.webp", [400, 688, 800, 1376], [[:lg, "50vw"], "100vw"]
  def srcset_tag(base_src, image_sizes, page_sizes, **kwargs)
    filepath, ext = base_src.split(".")
    kwargs[:srcset] = image_sizes.map do |size|
      "#{asset_url("#{filepath}-#{size}w.#{ext}")} #{size}w"
    end.join(", ")

    size_mappings = { sm: 640, md: 768, lg: 1024, xl: 1280 }
    kwargs[:sizes] = Array(page_sizes).map do |pair|
      if pair.is_a?(Array)
        "(min-width: #{size_mappings[pair[0].to_sym]}px) #{pair[1]}"
      else
        pair
      end
    end.join(", ")

    src = "#{filepath}-#{image_sizes.last}w.#{ext}"
    image_tag(src, **kwargs)
  end
end
