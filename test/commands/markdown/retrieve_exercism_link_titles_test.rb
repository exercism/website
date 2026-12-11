require "test_helper"

class Markdown::RetrieveExercismLinkTitlesTest < ActiveSupport::TestCase
  test "gives the titles of tracks, exercises, published solutions and profiles" do
    track = create :track, slug: "bash", title: "Bash"
    exercise = create :practice_exercise, track:, slug: "game-of-life", title: "Conway's Game of Life"
    author = create :user, handle: "k8s3dnih9"
    create :practice_solution, :published, user: author, exercise: exercise
    create :user_profile, user: author

    titles = retrieve(
      "https://exercism.org/tracks/bash",
      "https://exercism.org/tracks/bash/exercises/game-of-life",
      "https://exercism.org/tracks/bash/exercises/game-of-life/solutions/k8s3dnih9",
      "https://exercism.org/profiles/k8s3dnih9"
    )

    assert_equal [
      "Bash on Exercism",
      "Conway's Game of Life in Bash on Exercism",
      "k8s3dnih9's solution for Conway's Game of Life in Bash on Exercism",
      "k8s3dnih9's profile on Exercism"
    ], titles.values
  end

  test "reads URLs with a locale, a query or a fragment, on our own host" do
    create :track, slug: "bash", title: "Bash"
    url = "#{Exercism::Routes.root_url.chomp('/')}/de/tracks/bash?x=1#top"

    assert_equal({ url => "Bash on Exercism" }, Markdown::RetrieveExercismLinkTitles.([url]))
  end

  test "titles stay in the default locale" do
    create :track, slug: "bash", title: "Bash"

    I18n.with_locale(:de) do
      assert_equal ["Bash on Exercism"], retrieve("https://exercism.org/tracks/bash").values
    end
  end

  test "gives a docs page's title" do
    create :document, section: :using, slug: "getting-started", title: "Getting started"

    assert_equal ["Getting started | Exercism's Docs"], retrieve("https://exercism.org/docs/using/getting-started").values
  end

  test "gives a forum thread's title, on our forum and at its old address on Discourse" do
    thread = create :forum_thread, title: "Help with :rocket: launch"

    titles = retrieve(
      "https://exercism.org/forum/t/#{thread.slug}/#{thread.id}",
      "https://exercism.org/forum/t/#{thread.slug}/#{thread.id}/3",
      "https://forum.exercism.org/t/old-slug/#{thread.id}/2"
    )

    assert_equal [thread.title_text] * 3, titles.values
  end

  test "leaves out pages that not everyone can see" do
    track = create :track, slug: "bash", active: false
    create :practice_exercise, track: create(:track, slug: "go"), slug: "secret", status: :wip
    create :user, handle: "no-profile"
    create :practice_solution, user: create(:user, handle: "unpublished"),
      exercise: create(:practice_exercise, track: create(:track, slug: "rust"), slug: "bob")
    hidden = create :forum_thread, category: Forum::Category.find(:building_moderators)

    titles = retrieve(
      "https://exercism.org/tracks/#{track.slug}",
      "https://exercism.org/tracks/go/exercises/secret",
      "https://exercism.org/profiles/no-profile",
      "https://exercism.org/tracks/rust/exercises/bob/solutions/unpublished",
      "https://exercism.org/forum/t/#{hidden.slug}/#{hidden.id}"
    )

    assert_empty titles
  end

  test "leaves out other sites, unknown pages and things that aren't web addresses" do
    create :track, slug: "bash"

    assert_empty retrieve(
      "https://example.com/tracks/bash",
      "https://exercism.org/tracks/bash/nonsense/page",
      "https://exercism.org/tracks/nope",
      "mailto:someone@exercism.org",
      "https://exercism.org:99999/x"
    )
  end

  private
  def retrieve(*urls) = Markdown::RetrieveExercismLinkTitles.(urls)
end
