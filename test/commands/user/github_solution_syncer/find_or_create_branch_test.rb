require "test_helper"

class User::GithubSolutionSyncer
  class FindOrCreateBranchTest < ActiveSupport::TestCase
    test "returns the branch when it exists" do
      stub_branch_request.to_return(branch_response)

      RetrieveObjectFormat.expects(:call).never

      assert_equal "sha", FindOrCreateBranch.("jane/solutions", "main", "token").commit.sha
    end

    %w[sha1 sha256].each do |object_format|
      test "creates the first commit in a #{object_format} repo" do
        Dir.mktmpdir do |dir|
          remote = "#{dir}/remote.git"
          system("git", "init", "--quiet", "--bare", "--object-format=#{object_format}", remote, exception: true)
          stub_branch_request.to_return({ status: 404 }, branch_response)
          stub_object_format_request(object_format)
          Mocha::Configuration.override(stubbing_non_public_method: :allow) do
            FindOrCreateBranch.any_instance.stubs(:repo_url).returns("file://#{remote}")

            FindOrCreateBranch.("jane/solutions", "main", "token")
          end

          assert_equal object_format, git(remote, "rev-parse", "--show-object-format")
          assert_equal "Initial empty commit", git(remote, "log", "-1", "--format=%s", "main")
        end
      end
    end

    private
    def stub_branch_request = stub_request(:get, "https://api.github.com/repos/jane/solutions/branches/main")

    def branch_response
      { status: 200, body: { commit: { sha: "sha" } }.to_json, headers: { "Content-Type" => "application/json" } }
    end

    def stub_object_format_request(object_format)
      stub_request(:get, "https://github.com/jane/solutions.git/info/refs?service=git-upload-pack").
        to_return(status: 200, body: "0000000eversion 2\n0019object-format=#{object_format}\n0000")
    end

    def git(dir, *args)
      stdout, status = Open3.capture2("git", "--git-dir=#{dir}", *args)
      raise "git #{args.first} failed" unless status.success?

      stdout.strip
    end
  end
end
