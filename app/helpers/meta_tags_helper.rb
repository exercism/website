module MetaTagsHelper
  def require_stylesheet(stylesheet)
    content_for :stylesheets do
      stylesheet_link_tag stylesheet, "data-turbo-track": "reload"
    end
  end

  def meta_title
    content_for?(:meta_title) ? content_for(:meta_title) : "Exercism"
  end

  # The title shown in the browser tab. It starts with the signed-in user's
  # unread notification count, as in "(3) Exercism", and the browser keeps the
  # count up to date (see app/javascript/utils/notifications-title.ts).
  def document_title(title = meta_title)
    count = unread_notifications_count
    return title unless count.positive?

    safe_join(["(#{count > 99 ? '99+' : count}) ", title])
  end

  # The site header shows the same count, so this counts once per request.
  def unread_notifications_count
    return 0 unless user_signed_in?
    return Current.unread_notifications_count unless Current.unread_notifications_count.nil?

    wait_for_notifications_to_be_marked_as_read! if respond_to?(:wait_for_notifications_to_be_marked_as_read!)
    Current.unread_notifications_count = current_user.notifications.unread.count
  end

  def meta_description
    content_for?(:meta_description) ? content_for(:meta_description) : I18n.t("helpers.meta_tags.default_description")
  end

  def meta_image_url
    content_for?(:meta_image) ? content_for(:meta_image) :
    "#{Exercism.config.website_icons_host}/meta/og.png"
  end

  def meta_url
    content_for?(:meta_url) ? content_for(:meta_url) : request.original_url.gsub(%r{/$}, "")
  end

  def canonical_url = canonical_url_for(content_for?(:canonical_url) ? content_for(:canonical_url) : nil)

  # The canonical URL for this request, given the one the page names. On a
  # page that names none, a locale-scoped route uses its own URL. Inertia
  # pages call this through Inertia::Page#meta.
  def canonical_url_for(url)
    if url.nil?
      return unless locale_scoped_route?

      url = "#{request.base_url}#{request.path}"
    end

    locale_scoped_route? ? Locale::SwapInUrl.(url, canonical_locale) : url
  end

  def hreflang_alternates = hreflang_alternates_for(canonical_url)

  def hreflang_alternates_for(canonical_url)
    return {} unless canonical_url.present? && locale_scoped_route?
    return {} if content_for?(:english_canonical)

    Locale::Alternates.(canonical_url)
  end

  # For pages whose substance reads the same in every locale, such as a
  # student's code, where only the chrome around it is translated. Every locale
  # declares the English URL as canonical and no alternates, so search engines
  # index one copy instead of one per served locale. robots.txt keeps crawlers
  # off the locale copies (see SitemapsController#robots_txt). Call it from the
  # page's view.
  def english_canonical! = content_for(:english_canonical, "true")

  def canonical_locale = content_for?(:english_canonical) ? I18n.default_locale : I18n.locale

  # The banner offering a visitor their own language is built client-side, so
  # every served locale's copy, name and path ships with the page. It varies by
  # URL alone, which is what keeps the page cacheable.
  def locale_banner_data
    return nil if I18n.available_locales.one?

    page_name = Locale::Name.(I18n.locale).native

    I18n.available_locales.index_with do |locale|
      native = Locale::Name.(locale).native

      I18n.with_locale(locale) do
        {
          name: native,
          dir: Locale::Direction.(locale),
          path: path_for_locale(locale),
          pre: I18n.t("components.locale_banner.pre", current: page_name),
          link: I18n.t("components.locale_banner.link", offered: native),
          dismiss: I18n.t("components.locale_banner.dismiss")
        }
      end
    end.to_json
  end

  def frontend_catalog_url = TranslationRepo.frontend_catalog_url(I18n.locale)

  def html_lang = I18n.locale == I18n.default_locale ? "en-US" : I18n.locale.to_s
  def html_dir = Locale::Direction.(I18n.locale)

  def track_meta_tags(user_track)
    content_for :meta_title, I18n.t("helpers.meta_tags.track.title", track_title: user_track.track_title)
    content_for :meta_description, I18n.t("helpers.meta_tags.track.description",
      track_title: user_track.track_title, num_exercises: user_track.num_exercises)
    content_for :canonical_url, track_url(user_track.track)
  end

  def concept_meta_tags(concept, user_track)
    content_for :meta_title, I18n.t("helpers.meta_tags.concept.title",
      concept_name: concept.name, track_title: user_track.track_title)
    content_for :meta_description, I18n.t("helpers.meta_tags.concept.description",
      concept_name: concept.name, track_title: user_track.track_title,
      num_exercises: user_track.num_exercises_for_concept(concept))
    content_for :canonical_url, track_concept_url(user_track.track, concept)
  end

  def exercise_meta_tags(exercise, user_track)
    content_for :meta_title, I18n.t("helpers.meta_tags.exercise.title",
      exercise_title: exercise.title, track_title: user_track.track_title)
    content_for :meta_description, I18n.t("helpers.meta_tags.exercise.description",
      exercise_title: exercise.title, track_title: user_track.track_title)
    content_for :canonical_url, track_exercise_url(user_track.track, exercise)
  end
end
