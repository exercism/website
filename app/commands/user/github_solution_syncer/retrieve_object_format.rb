class User::GithubSolutionSyncer
  # Repos can use SHA-1 or SHA-256 object IDs, and git can only push to a repo
  # that uses the same format. GitHub lists the format in the capabilities it
  # sends to git clients, even for an empty repo.
  class RetrieveObjectFormat
    include Mandate

    initialize_with :repo_full_name, :token

    def call = capabilities[/object-format=(\w+)/, 1] || "sha1"

    private
    def capabilities
      RestClient.get(
        "https://github.com/#{repo_full_name}.git/info/refs?service=git-upload-pack",
        {
          "Authorization" => "Basic #{Base64.strict_encode64("x-access-token:#{token}")}",
          "Git-Protocol" => "version=2"
        }
      ).body.b
    end
  end
end
