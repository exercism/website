module Git
  class MissingCommitError < RuntimeError
  end

  class Repository
    extend Mandate::Memoize

    MAIN_BRANCH_REF = "main".freeze

    # Tests use the copies of Exercism's repos in test/repos, so that
    # they never need to clone anything from GitHub.
    def self.url_for(repo_name)
      return "file://#{Rails.root / 'test' / 'repos' / repo_name}" if Rails.env.test?

      "https://github.com/exercism/#{repo_name}"
    end

    def self.repos_fetched_in_test = @repos_fetched_in_test ||= Set.new

    def initialize(repo_url: nil, branch_ref: nil)
      @repo_name = repo_url.split("/").last

      if Rails.env.development? && ENV["GIT_CONTENT_REPO"].present?
        @repo_url = ENV["GIT_CONTENT_REPO"]
      elsif repo_url
        @repo_url = repo_url
      elsif Rails.env.test?
        @repo_url = "file://#{Rails.root / 'test' / 'repos' / 'track'}"
      else
        @repo_url = repo_url || "https://github.com/exercism/#{repo_name}"
      end

      @branch_ref = branch_ref || ENV["GIT_CONTENT_BRANCH"].presence || MAIN_BRANCH_REF

      fetch! if keep_up_to_date?
    end

    def head_commit = active_branch.target
    def head_sha = head_commit.oid

    def read_json_blob(commit, path)
      raw = read_file_blob(commit, path, "{}")
      JSON.parse(raw, symbolize_names: true)
    end

    def read_toml_blob(commit, path)
      raw = read_file_blob(commit, path, "")
      TOML.load(raw)
    end

    def read_text_blob(commit, path)
      read_file_blob(commit, path, "")
    end

    def read_translated_text_blob(commit, path)
      return read_text_blob(commit, path) if I18n.locale == I18n.default_locale

      oid = find_file_oid(commit, path)
      translation = TranslationRepo.content(I18n.locale, oid, File.extname(path))
      return translation if translation

      TranslationRepo.report_missing_content!(I18n.locale, oid, path)
      ""
    rescue Rugged::TreeError
      ""
    end

    def translated?(commit, path)
      return true if I18n.locale == I18n.default_locale

      File.exist?(TranslationRepo.content_path(I18n.locale, find_file_oid(commit, path), File.extname(path)))
    rescue Rugged::TreeError
      true # No English, so nothing to translate
    end

    def read_file_blob(commit, path, default = nil)
      oid = find_file_oid(commit, path)
      read_blob(oid, default)
    rescue Rugged::TreeError
      default
    end

    def read_blob(oid, default = nil)
      blob = lookup(oid)
      blob.present? ? blob.text : default
    end

    def lookup_commit(sha, update_on_failure: true)
      return head_commit if sha == "HEAD"

      raise MissingCommitError, sha if sha.blank?

      lookup(sha).tap do |object|
        raise 'wrong-type' if object.type != :commit
      end
    rescue Rugged::OdbError, Rugged::InvalidError
      raise MissingCommitError, sha unless update_on_failure

      fetch!
      lookup_commit(sha, update_on_failure: false)
    end

    def file_exists?(commit, path)
      !!commit.tree.path(path)
    rescue Rugged::TreeError
      false
    end

    def find_file_oid(commit, path)
      entry = commit.tree.path(path)
      raise "Not a blob" if entry[:type] != :blob

      entry[:oid]
    end

    def fetch_tree(commit, path)
      entry = commit.tree.path(path)
      raise "Not a tree" if entry[:type] != :tree

      lookup(entry[:oid])
    end

    def lookup(*args)
      rugged_repo.lookup(*args)
    end

    def fetch!
      system("cd #{repo_dir} && git fetch --force origin #{branch_ref}:#{branch_ref}", out: File::NULL, err: File::NULL)
    rescue Rugged::NetworkError => e
      # Don't block development offline
      Rails.logger.info e.message
    end

    private
    attr_reader :repo_name, :repo_url, :branch_ref

    def active_branch
      rugged_repo.branches[branch_ref]
    end

    def repo_dir
      return "#{repos_dir}/test/#{repo_url.gsub(/[^a-z0-9]/, '')}" if Rails.env.test?

      "#{repos_dir}/#{repo_name}"
    end

    memoize
    def repos_dir
      # Parallel test workers each get their own cache, so they never
      # clone or fetch into the same repo at the same time.
      return ["./test/tmp/git_repo_cache", TestSuffix.worker].compact.join("_") if Rails.env.test?

      Exercism.config.efs_repositories_mount_point
    end

    memoize
    def rugged_repo
      unless File.directory?(repo_dir)
        cmd = [
          "git clone",
          "--bare",
          "-c core.sharedRepository=true",
          ("--single-branch" if branch_ref == MAIN_BRANCH_REF),
          repo_url,
          repo_dir
        ].join(" ")
        system(cmd)

        fetch!
      end

      Rugged::Repository.new(repo_dir)
    rescue StandardError => e
      Rails.logger.error "Failed to clone repo #{repo_url}"
      Rails.logger.error e.message
      raise
    end

    # In development, GIT_ALWAYS_FETCH_ORIGIN fetches every time
    # to stay up to date. In production we schedule this based
    # off webhooks instead.
    #
    # In tests, the repos in test/repos don't change during a run,
    # so we fetch each one the first time a process uses it.
    # lookup_commit still fetches if a commit is missing.
    memoize
    def keep_up_to_date?
      return !!self.class.repos_fetched_in_test.add?([repo_dir, branch_ref]) if Rails.env.test?

      !!ENV["GIT_ALWAYS_FETCH_ORIGIN"]
    end
  end
end
