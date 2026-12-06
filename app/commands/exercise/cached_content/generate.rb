# Reads an exercise's introduction and instructions from git and parses
# them to HTML. This is the expensive work the cache exists to avoid: a
# git read per document plus a full markdown parse and sanitisation pass.
#
# When there is a solution we render its content rather than the
# exercise's, because an out-of-date solution must keep showing the
# instructions of the version it was last tested against.
class Exercise::CachedContent::Generate
  include Mandate

  initialize_with :exercise, :solution

  def call
    {
      introduction: Markdown::Parse.(source.introduction),
      instructions: Markdown::Parse.(source.instructions),
      for_newer_version: !!solution&.docs_for_newer_version?
    }
  end

  private
  def source = solution || exercise
end
