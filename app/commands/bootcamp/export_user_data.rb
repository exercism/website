require 'zip'

# Builds a zip of the code a user has written in the bootcamp: their latest
# code for every exercise they have submitted to, and their custom functions.
# Each file sits in a folder named after its project and is named
# after the exercise slug (e.g. string-puzzles/pangram.jiki). Exercises with no
# project go in the zip root. CSS and frontend exercises store HTML, CSS and JS
# together, so they become one file per part (e.g. coffee-links.html and
# coffee-links.css).
#
# Custom functions go in custom-functions/<short_name>.jiki. A function that
# still has an empty body is skipped, which covers predefined functions
# (stubs created for every user, with the tests set by us) that the student has
# not filled in yet. Predefined functions the student has implemented are
# included, as that code is theirs.
class Bootcamp::ExportUserData
  include Mandate
  extend Mandate::Memoize

  initialize_with :user

  def call
    file_stream = Zip::OutputStream.write_buffer do |zip|
      files.each do |filename, content|
        zip.put_next_entry filename
        zip.print content
      end
    end

    file_stream.rewind
    file_stream.read
  end

  private
  def files
    solution_files + custom_function_files
  end

  def solution_files
    solutions.flat_map do |solution|
      files_for(solution.exercise, solution_code(solution), path_base_for(solution.exercise))
    end
  end

  def custom_function_files
    used_names = Set.new
    custom_functions.map do |function|
      ["custom-functions/#{unique_name(function.short_name, used_names)}.jiki", custom_function_content(function)]
    end
  end

  memoize
  def custom_functions
    user.bootcamp_custom_functions.order(:id).reject { |function| empty_body?(function.code) }
  end

  # Matches code such as "function my#name with a, b do\n\n\nend".
  def empty_body?(code) = code.to_s.match?(/\Afunction\b[^\n]*?\bdo\s*end\s*\z/m)

  # Turns anything that isn't a letter, number, underscore or dash into an
  # underscore. Empty names become "function", and repeats get -2, -3, etc.
  def unique_name(short_name, used_names)
    base = short_name.gsub(/[^A-Za-z0-9_-]/, "_").gsub(/\A[._]+|\.+\z/, "").presence || "function"
    name = base
    counter = 1
    name = "#{base}-#{counter += 1}" while used_names.include?(name.downcase)
    used_names << name.downcase
    name
  end

  # The description, dependencies and tests go in a comment header, so the
  # file stays a single readable .jiki file.
  def custom_function_content(function)
    header = []
    header << "Description: #{function.description}" if function.description.present?
    header << "Depends on: #{Array(function.depends_on).join(', ')}" if function.depends_on.present?
    header << "Tests:" << test_lines(function) if function.tests.present?
    return function.code if header.empty?

    "#{header.flatten.map { |line| "// #{line}".rstrip }.join("\n")}\n\n#{function.code}"
  end

  def test_lines(function)
    function.tests.map { |test| "  #{function.name}(#{test[:args]}) should return #{test[:expected]}" }
  end

  memoize
  def solutions
    user.bootcamp_solutions.includes(exercise: :project).select { |solution| latest_submissions[solution.id] }
  end

  # The newest submission per solution, in a single query.
  memoize
  def latest_submissions
    ids = Bootcamp::Submission.where(solution_id: user.bootcamp_solutions.select(:id)).group(:solution_id).maximum(:id)
    Bootcamp::Submission.where(id: ids.values).index_by(&:solution_id)
  end

  def solution_code(solution) = latest_submissions[solution.id].code

  def files_for(exercise, code, base)
    case language_for(exercise)
    when "jikiscript" then { "#{base}.jiki" => code }
    when "javascript" then { "#{base}.js" => code }
    when "css" then parts_for(code, base, %w[html css])
    when "frontend" then parts_for(code, base, %w[html css js])
    else { "#{base}.txt" => code }
    end.to_a
  end

  # An exercise whose content has been removed from bootcamp_content has no
  # config.json to read, so its language is unknown and the code is exported
  # as a .txt file.
  def language_for(exercise)
    exercise.language
  rescue Errno::ENOENT
    nil
  end

  def parts_for(code, base, extensions)
    parsed = JSON.parse(code)
    extensions.index_with { |ext| parsed[ext].to_s }.transform_keys { |ext| "#{base}.#{ext}" }
  rescue JSON::ParserError
    { "#{base}.txt" => code }
  end

  # Slugs are unique within a project, so a folder per project keeps files
  # apart. Only exercises with no project share a folder (the root), so a
  # repeated slug there is unlikely, but it would overwrite a file.
  def path_base_for(exercise)
    exercise.project ? "#{exercise.project.slug}/#{exercise.slug}" : exercise.slug
  end
end
