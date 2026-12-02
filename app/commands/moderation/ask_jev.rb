class Moderation::AskJev
  include Mandate

  Result = Struct.new(:flagged, :reason) do
    def flagged? = flagged
  end

  initialize_with :content

  # The call to Jev comes next. Until then, nothing is flagged.
  def call
    Result.new(false, nil)
  end
end
