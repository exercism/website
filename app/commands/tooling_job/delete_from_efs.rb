class ToolingJob::DeleteFromEFS
  include Mandate

  # Each run is an rm_rf over NFS (a network request per file), so it takes
  # seconds and nothing waits for it. Keep it off the default queue.
  queue_as :background

  initialize_with :efs_dir

  def call
    return if efs_dir == "/mnt/efs/tooling_jobs/canary"
    return unless Dir.exist?(efs_dir)

    FileUtils.rm_rf(efs_dir)
  end
end
