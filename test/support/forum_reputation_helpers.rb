module ForumReputationHelpers
  # Makes Jev answer Forum::Thread::DetermineHelpLevels's questions. Contributions
  # are keyed by handle, and solver is a handle or "nobody".
  def stub_jev_help!(needs_help: 0.9, solver: "nobody", solver_probabilities: { solver => 1.0 }, contributions: {})
    answers = {
      needs_help: { type: "noul", noul: needs_help },
      solver: { type: "choice", choice: solver, probabilities: solver_probabilities },
      **contributions.to_h { |handle, choice| ["contribution:#{handle}", { type: "choice", choice: choice.to_s }] }
    }
    stub_request(:post, Exercism.config.jev_api_url).to_return(
      status: 200,
      headers: { "Content-Type" => "application/json" },
      body: { answers: }.to_json
    )
  end
end
