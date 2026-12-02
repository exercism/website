require 'zip'

# Builds a zip of a user's latest code for every bootcamp exercise they have
# submitted to. Each file sits in a folder named after its project and is named
# after the exercise slug (e.g. string-puzzles/pangram.jiki). Exercises with no
# project go in the zip root. CSS and frontend exercises store HTML, CSS and JS
# together, so they become one file per part (e.g. coffee-links.html and
# coffee-links.css).
class Bootcamp::Solution::ExportToZip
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
    solutions.flat_map do |solution|
      files_for(solution.exercise, solution_code(solution), path_base_for(solution.exercise))
    end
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
