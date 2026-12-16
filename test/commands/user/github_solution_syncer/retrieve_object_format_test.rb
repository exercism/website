require "test_helper"

class User::GithubSolutionSyncer
  class RetrieveObjectFormatTest < ActiveSupport::TestCase
    test "returns sha256 when the repo advertises it" do
      stub_request(:get, "https://github.com/jane/solutions.git/info/refs?service=git-upload-pack").
        with(basic_auth: %w[x-access-token token], headers: { "Git-Protocol" => "version=2" }).
        to_return(status: 200, body: "0000000eversion 2\n0013ls-refs=unborn\n0019object-format=sha256\n0000")

      assert_equal "sha256", RetrieveObjectFormat.("jane/solutions", "token")
    end

    test "returns sha1 when the repo advertises it" do
      stub_request(:get, "https://github.com/jane/solutions.git/info/refs?service=git-upload-pack").
        to_return(status: 200, body: "0000000eversion 2\n0017object-format=sha1\n0000")

      assert_equal "sha1", RetrieveObjectFormat.("jane/solutions", "token")
    end

    test "returns sha1 when the repo advertises no format" do
      stub_request(:get, "https://github.com/jane/solutions.git/info/refs?service=git-upload-pack").
        to_return(status: 200, body: "0000000eversion 2\n0013ls-refs=unborn\n0000")

      assert_equal "sha1", RetrieveObjectFormat.("jane/solutions", "token")
    end
  end
end
