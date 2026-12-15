require 'test_helper'

class Bootcamp::ExportUserDataTest < ActiveSupport::TestCase
  def unzip(data)
    Zip::File.open_buffer(StringIO.new(data)).to_h { |entry| [entry.name, entry.get_input_stream.read] }
  end

  def create_solution(user, slug, project: nil, codes: [])
    project ||= Bootcamp::Project.find_by(slug: "string-puzzles") || create(:bootcamp_project, slug: "string-puzzles")
    exercise = create(:bootcamp_exercise, slug:, project:)
    solution = create(:bootcamp_solution, user:, exercise:)
    codes.each { |code| create :bootcamp_submission, solution:, code: }
    solution
  end

  test "exports the latest submission in a project folder" do
    user = create :user
    Bootcamp::Exercise.any_instance.stubs(:language).returns("jikiscript")
    create_solution(user, "two-fer", codes: ["old code", "new code"])

    assert_equal({ "string-puzzles/two-fer.jiki" => "new code" }, unzip(Bootcamp::ExportUserData.(user)))
  end

  test "skips solutions without submissions and other users' solutions" do
    user = create :user
    create_solution(user, "no-submissions")
    create_solution(create(:user), "someone-else", codes: ["x"])

    assert_empty unzip(Bootcamp::ExportUserData.(user))
  end

  test "keeps the same exercise slug from different projects in separate folders" do
    user = create :user
    Bootcamp::Exercise.any_instance.stubs(:language).returns("jikiscript")
    create_solution(user, "same", project: create(:bootcamp_project, slug: "one"), codes: ["a"])
    create_solution(user, "same", project: create(:bootcamp_project, slug: "two"), codes: ["b"])

    assert_equal({ "one/same.jiki" => "a", "two/same.jiki" => "b" }, unzip(Bootcamp::ExportUserData.(user)))
  end

  test "exports as .txt when the exercise's language is unknown" do
    user = create :user
    Bootcamp::Exercise.any_instance.stubs(:language).returns(nil)
    create_solution(user, "two-fer", codes: ["code"])

    assert_equal({ "string-puzzles/two-fer.txt" => "code" }, unzip(Bootcamp::ExportUserData.(user)))
  end

  test "uses the right extension for each language" do
    user = create :user
    Bootcamp::Exercise.any_instance.stubs(:language).returns("javascript")
    create_solution(user, "js-one", codes: ["let a"])

    assert_equal({ "string-puzzles/js-one.js" => "let a" }, unzip(Bootcamp::ExportUserData.(user)))
  end

  test "splits css and frontend code into one file per part" do
    user = create :user
    Bootcamp::Exercise.any_instance.stubs(:language).returns("frontend")
    create_solution(user, "page", codes: [{ html: "<p>", css: "p{}", js: "go()" }.to_json])

    assert_equal({ "string-puzzles/page.html" => "<p>", "string-puzzles/page.css" => "p{}", "string-puzzles/page.js" => "go()" },
      unzip(Bootcamp::ExportUserData.(user)))
  end

  test "adds custom functions in custom-functions/ with a comment header" do
    user = create :user
    create :bootcamp_custom_function, user:, name: "my#starts_with", description: "Checks a prefix",
      code: "function my#starts_with with a, b do\n  return true\nend",
      depends_on: ["my#length"],
      tests: [{ uuid: "1", args: '"rubber", "rub"', expected: "true" }]
    create :bootcamp_custom_function, user:, name: "my#plain", description: "", code: "function my#plain do\n  return 1\nend"

    files = unzip(Bootcamp::ExportUserData.(user))

    assert_equal_arrays %w[custom-functions/plain.jiki custom-functions/starts_with.jiki], files.keys
    assert_equal "function my#plain do\n  return 1\nend", files["custom-functions/plain.jiki"]
    assert_equal <<~JIKI.chomp, files["custom-functions/starts_with.jiki"]
      // Description: Checks a prefix
      // Depends on: my#length
      // Tests:
      //   my#starts_with("rubber", "rub") should return true

      function my#starts_with with a, b do
        return true
      end
    JIKI
  end

  test "adds no custom-functions folder when the user has none" do
    user = create :user
    create :bootcamp_custom_function, user: create(:user)

    assert_empty unzip(Bootcamp::ExportUserData.(user))
  end

  test "skips custom functions with an empty body, such as untouched predefined ones" do
    user = create :user
    create :bootcamp_custom_function, user:, predefined: true, name: "my#starts_with",
      code: "function my#starts_with with str, sub do\n\n\nend"
    create :bootcamp_custom_function, user:, name: "my#blank", code: "function my#blank do\n\n\nend"
    create :bootcamp_custom_function, user:, predefined: true, name: "my#length",
      code: "function my#length with measurable do\n  return 1\nend"

    assert_equal ["custom-functions/length.jiki"], unzip(Bootcamp::ExportUserData.(user)).keys
  end

  test "makes custom function file names safe and unique" do
    user = create :user
    code = "function f do\n  return 1\nend"
    ["my#a/b", "my#a_b", "my#a b", "my#..", "my#", "my#héllo wörld"].each do |name|
      create :bootcamp_custom_function, user:, name:, code:, description: ""
    end

    names = unzip(Bootcamp::ExportUserData.(user)).keys.map { |k| k.delete_prefix("custom-functions/").delete_suffix(".jiki") }
    assert_equal_arrays %w[a_b a_b-2 a_b-3 function function-2 h_llo_w_rld], names
  end
end
