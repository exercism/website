#!/usr/bin/env ruby
# Rebuild the test timings file from the timings recorded by recent Tests runs.
#
# Usage: update-test-timings.rb <timings.json> <run-dir>...
#
# Each run directory holds the test-timings-* artifacts of one run, newest
# first. If a file was split across batches, it appears in several
# artifacts, so the script adds up its times within each run. Each file then
# gets the median of its times across the runs, because one run's times vary
# a lot (a system test file can take 1 second in one run and 24 in the next).
# The newest run lists the files, so deleted test files drop out.
#
# Every run changes the times a little. If a test file was added or removed,
# or the times moved by more than THRESHOLD overall, the script rewrites the
# timings file. It prints what changed either way.

require 'json'

THRESHOLD = 0.2

path = ARGV.shift
run_dirs = ARGV
abort "Usage: update-test-timings.rb <timings.json> <run-dir>..." if run_dirs.empty?

runs = run_dirs.map do |dir|
  files = Dir["#{dir}/**/test-timings.json"]
  abort "No timings in #{dir}" if files.empty?

  files.each_with_object(Hash.new(0.0)) do |file, times|
    JSON.parse(File.read(file)).each { |test_file, time| times[test_file] += time }
  end
end

timings = runs.first.keys.sort.to_h do |file|
  times = runs.filter_map { |run| run[file] }.sort
  [file, times[times.size / 2].round(2)]
end

current = File.exist?(path) ? JSON.parse(File.read(path)) : {}
added = timings.keys - current.keys
removed = current.keys - timings.keys
kept = timings.keys & current.keys
old_total = kept.sum { |file| current[file] }
moved = kept.sum { |file| (timings[file] - current[file]).abs }
moved_share = old_total.zero? ? 0 : moved / old_total

files = ->(n) { n == 1 ? "1 test file" : "#{n} test files" }
puts "This update adds #{files.(added.size)} and removes #{files.(removed.size)}, " \
     "and the times moved by #{(moved_share * 100).round}% overall."
exit if added.empty? && removed.empty? && moved_share <= THRESHOLD

File.write(path, "#{JSON.pretty_generate(timings)}\n")
