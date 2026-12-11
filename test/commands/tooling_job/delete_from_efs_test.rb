require "test_helper"

class ToolingJob::DeleteFromEFSTest < ActiveJob::TestCase
  test "is queued on the background queue" do
    ToolingJob::DeleteFromEFS.defer("/mnt/efs/tooling_jobs/2026/01/01/abc")

    assert_enqueued_with job: MandateJob, queue: "background"
  end

  test "deletes the directory" do
    Dir.mktmpdir do |tmp|
      dir = File.join(tmp, "job")
      FileUtils.mkdir_p(dir)
      File.write(File.join(dir, "file.txt"), "x")

      ToolingJob::DeleteFromEFS.(dir)

      refute Dir.exist?(dir)
    end
  end
end
