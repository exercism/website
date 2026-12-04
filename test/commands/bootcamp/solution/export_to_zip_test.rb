require 'test_helper'

class Bootcamp::Solution::ExportToZipTest < ActiveSupport::TestCase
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

    assert_equal({ "string-puzzles/two-fer.jiki" => "new code" }, unzip(Bootcamp::Solution::ExportToZip.(user)))
  end

  test "skips solutions without submissions and other users' solutions" do
    user = create :user
    create_solution(user, "no-submissions")
    create_solution(create(:user), "someone-else", codes: ["x"])

    assert_empty unzip(Bootcamp::Solution::ExportToZip.(user))
  end

  test "keeps the same exercise slug from different projects in separate folders" do
    user = create :user
    Bootcamp::Exercise.any_instance.stubs(:language).returns("jikiscript")
    create_solution(user, "same", project: create(:bootcamp_project, slug: "one"), codes: ["a"])
    create_solution(user, "same", project: create(:bootcamp_project, slug: "two"), codes: ["b"])

    assert_equal({ "one/same.jiki" => "a", "two/same.jiki" => "b" }, unzip(Bootcamp::Solution::ExportToZip.(user)))
  end

  test "exports as .txt when the exercise's content is missing" do
    user = create :user
    Bootcamp::Exercise.any_instance.stubs(:language).raises(Errno::ENOENT)
    create_solution(user, "two-fer", codes: ["code"])

    assert_equal({ "string-puzzles/two-fer.txt" => "code" }, unzip(Bootcamp::Solution::ExportToZip.(user)))
  end

  test "uses the right extension for each language" do
    user = create :user
    Bootcamp::Exercise.any_instance.stubs(:language).returns("javascript")
    create_solution(user, "js-one", codes: ["let a"])

    assert_equal({ "string-puzzles/js-one.js" => "let a" }, unzip(Bootcamp::Solution::ExportToZip.(user)))
  end

  test "splits css and frontend code into one file per part" do
    user = create :user
    Bootcamp::Exercise.any_instance.stubs(:language).returns("frontend")
    create_solution(user, "page", codes: [{ html: "<p>", css: "p{}", js: "go()" }.to_json])

    assert_equal({ "string-puzzles/page.html" => "<p>", "string-puzzles/page.css" => "p{}", "string-puzzles/page.js" => "go()" },
      unzip(Bootcamp::Solution::ExportToZip.(user)))
  end
end
