require "test_helper"

# A thread list's URL is /forum/<category>[/<area>][/<track or general>[/<exercise>]]
# (see Forum::ResolveListPath). These tests fail if a category or a track
# would take a word that has another meaning in that place, which would leave
# it without a list of its own. An exercise only ever follows a track, so no
# exercise slug can be ambiguous.
class Forum::ReservedSlugsTest < ActiveSupport::TestCase
  # Every track on Exercism, from the exercism-track repos on GitHub and the
  # track list in db/seeds.rb. Add new tracks here. Forum::ResolveListPath
  # also reports to Sentry if it finds a track with a reserved slug.
  TRACK_SLUGS = %w[
    05ab1e 8th abap ada arm32-assembly arm64-assembly arturo awk babashka ballerina bash batch bqn c c3lang cairo
    ceylon cfml chapel clojure clojurescript cobol coffeescript common-lisp coq cpp crystal csharp d dart dataweave
    delphi dyalog-apl elixir elm emacs-lisp erlang euphoria factor forth fortran free-pascal fsharp func futhark
    gdscript gleam gnu-apl gnucobol go groovy harbour haskell haxe hlsl idris io j jai java javascript
    javascript-legacy jq julia kotlin lean lfe lua mips moonscript nim nix nushell objective-c ocaml odin perl5
    pharo-smalltalk phix php plsql pony powershell prolog purescript pyret python qsharp r racket raku reasonml red
    rescript research_experiment_1 rexx risc-v roc ruby rust sather scala scheme sed seed7 shen sml snobol4
    solidity sqlite squirrel swift system-verilog tact tasm tcl typescript uiua unison vbnet vimscript vlang wasm
    wren x86-64-assembly yamlscript z3 zig
  ].freeze

  test "no category's slug is one of the forum's route words" do
    assert_empty Forum::Category.top_level.map(&:slug) & Forum::RESERVED_CATEGORY_SLUGS
  end

  test "the reserved track words are general and the areas' slugs, old and new" do
    areas = Forum::Category.all.select(&:parent).flat_map { |area| [area.slug, *area.old_slugs] }

    assert_equal ["general", *areas].sort, Forum::RESERVED_TRACK_SLUGS.sort
  end

  test "no track's slug is reserved" do
    slugs = TRACK_SLUGS + Track.pluck(:slug)

    assert_empty slugs & Forum::RESERVED_TRACK_SLUGS
  end
end
