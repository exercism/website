require 'json'
require 'digest'
require 'open3'

module TranslationRepo
  URL = "https://github.com/exercism/i18n.git".freeze
  BRANCH = "main".freeze
  OID_FORMAT = /\A[0-9a-f]{40}\z/
  REPO_NAME_FORMAT = /\A[A-Za-z0-9][A-Za-z0-9._-]*\z/

  CHECK_INTERVAL_SECONDS = 10

  class << self
    def root = Pathname.new(Exercism.config.efs_repositories_mount_point) / "i18n"

    def version
      now = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      return @version if @version_read_at && now - @version_read_at < CHECK_INTERVAL_SECONDS

      @version_read_at = now
      @version = read_head
    end

    def cache_key(locale = I18n.locale)
      return locale.to_s if locale.to_sym == I18n.default_locale

      [locale, locale_tree_sha(locale) || version].compact.join("-")
    end

    def backend_catalog_path(locale) = root / "locales" / locale.to_s / "website" / "backend.json"
    def frontend_catalog_path(locale) = root / "locales" / locale.to_s / "website" / "frontend.json"

    def frontend_catalog_url(locale)
      return if locale.to_sym == I18n.default_locale

      hash = frontend_catalog_hash(locale) or return
      "/i18n/#{locale}/frontend-#{hash}.json"
    end

    def frontend_catalog_hash(locale) = frontend_catalog(locale)&.fetch(:hash)

    # The catalog's JSON, as the SSR server needs it to render a page in the
    # locale. It is kept with its hash, so it is always the version that
    # frontend_catalog_url names for the browser.
    def frontend_catalog_json(locale)
      return if locale.to_sym == I18n.default_locale

      frontend_catalog(locale)&.fetch(:json)
    end

    def catalog_hash(bytes) = Digest::SHA256.hexdigest(bytes)[0, 12]

    # Every version of a locale's frontend catalog is kept in the S3 cache bucket,
    # because pages rendered against an old version keep asking for it. The route
    # restricts the locale and the hash.
    def frontend_catalog_s3_key(locale, hash)
      "i18n/frontend/#{locale}/#{hash}.json"
    end

    def content_path(locale, blob_id, extension)
      raise ArgumentError, "Not a git blob id: #{blob_id}" unless OID_FORMAT.match?(blob_id)

      root / "locales" / locale.to_s / "content" / blob_id[0, 2] / blob_id[2, 2] / "#{blob_id[4..]}#{extension}"
    end

    def content(locale, blob_id, extension)
      File.read(content_path(locale, blob_id, extension))
    rescue Errno::ENOENT
      nil
    end

    def report_missing_content!(locale, blob_id, path)
      message = "Missing #{locale} content: #{path} (#{blob_id})"
      Rails.logger.warn(message)
      Sentry.capture_message(message, level: :warning, tags: { locale: locale.to_s },
        fingerprint: ["i18n-missing-content", locale.to_s, blob_id])
    end

    def expire!
      @version_read_at = nil
      @frontend_catalogs = nil
      @metadata_catalogs = nil
      @locale_tree_shas = nil
    end

    private
    def frontend_catalog(locale)
      catalogs = frontend_catalogs
      return catalogs[locale.to_sym] if catalogs.key?(locale.to_sym)

      json = File.read(frontend_catalog_path(locale), mode: "rb", encoding: Encoding::UTF_8)
      hash = catalog_hash(json)
      TranslationRepo::SaveFrontendCatalog.defer(locale.to_s, hash)
      catalogs[locale.to_sym] = { hash:, json: }
    rescue Errno::ENOENT
      # A missing catalog is not remembered, so one that appears later is served
      # without waiting for the checkout's head to move.
      nil
    end

    def frontend_catalogs
      version = self.version
      @frontend_catalogs = [version, {}] unless @frontend_catalogs && @frontend_catalogs.first == version
      @frontend_catalogs.last
    end

    def locale_tree_sha(locale)
      shas = locale_tree_shas
      return shas[locale.to_sym] if shas.key?(locale.to_sym)

      shas[locale.to_sym] = read_locale_tree_sha(locale)
    end

    def locale_tree_shas
      version = self.version
      @locale_tree_shas = [version, {}] unless @locale_tree_shas && @locale_tree_shas.first == version
      @locale_tree_shas.last
    end

    def read_locale_tree_sha(locale)
      output, status = Open3.capture2e("git", "rev-parse", "HEAD:locales/#{locale}", chdir: root.to_s)
      return unless status.success?

      sha = output.strip
      sha if OID_FORMAT.match?(sha)
    rescue Errno::ENOENT, Errno::ENOTDIR
      nil
    end

    def read_head
      head = File.read(root / ".git" / "HEAD").strip
      sha = head.start_with?("ref: ") ? resolve_ref(head.delete_prefix("ref: ")) : head
      sha if OID_FORMAT.match?(sha.to_s)
    rescue Errno::ENOENT, Errno::ENOTDIR
      nil
    end

    def resolve_ref(ref)
      File.read(root / ".git" / ref).strip
    rescue Errno::ENOENT
      File.foreach(root / ".git" / "packed-refs") do |line|
        sha, name = line.split(" ", 2)
        return sha if name&.strip == ref
      end
      nil
    end
  end
end

require_relative 'translation_repo/metadata'
require_relative 'translation_repo/backend'
