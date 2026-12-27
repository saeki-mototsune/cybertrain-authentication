require "cybertrain/cli"
require "cybertrain/test"
require_relative "../../cybertrain/generators/authentication_generator"

# The code `cybertrain generate authentication` writes reads the time through
# Cybertrain::Clock (Time.current), so that travel_to moves a lock, a link and
# a sign-in in an application's tests. The one text here that reads it
# directly is the block 0.4 wrote into ApplicationController, which the upgrade
# must match as it was. authentication/tests.rb is left out: what it writes are
# the application's tests, which stop the clock with travel_to(Time.now).
ROOT = File.expand_path("../..", __dir__)
WRITERS = ["cybertrain/generators/authentication/files.rb", "cybertrain/generators/authentication_generator.rb"].freeze
LEGACY = Cybertrain::Generators::Authentication::LEGACY_APPLICATION_CONTROLLER_BLOCKS
IDENTIFIER_BYTES = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_"

# Whether `line` reads the time some other way than through the Clock.
def reads_time_directly?(line)
  return true if line.include?("Time.now") || line.include?("Time::now")
  return true if line.include?("Date.today") || line.include?("DateTime.now")
  return true if line.include?("CLOCK_REALTIME")

  at = line.index("Time.new")
  while !at.nil?
    after = line[at + 8, 1].to_s
    # Time.new( takes a date; Time.new alone is the current time.
    return true if after.empty?
    return true unless after == "(" || IDENTIFIER_BYTES.include?(after)

    at = line.index("Time.new", at + 8)
  end
  false
end

test "0.4's block is the only text here that reads the time directly" do
  files = Dir.glob("cybertrain/**/*.rb", base: ROOT)
  assert_equal ["cybertrain/generators/authentication/tests.rb"], files - WRITERS
  assert_equal [], WRITERS - files
  # Each line that does, as [file, line], comment lines left out.
  hits = WRITERS.flat_map do |path|
    File.read(File.join(ROOT, path)).lines.reject { |line| line.lstrip.start_with?("#") }
        .select { |line| reads_time_directly?(line) }.map { |line| [path, line.strip] }
  end
  legacy = LEGACY.flat_map(&:lines).select { |line| reads_time_directly?(line) }.map(&:strip)
  assert_equal ["if created_at.nil? || (lifetime > 0 && created_at.to_i + lifetime <= Time.now.to_i)"], legacy
  assert_equal legacy.map { |line| ["cybertrain/generators/authentication/files.rb", line] }, hits
end

test "the scan's patterns catch each way of reading the time" do
  assert reads_time_directly?("x = Time.now.to_i")
  assert reads_time_directly?("x = Time.new\n")
  assert reads_time_directly?("x = Time.new.utc")
  assert reads_time_directly?("x = Time.new")
  assert reads_time_directly?("d = Date.today")
  assert reads_time_directly?("d = DateTime.now")
  assert reads_time_directly?("us = Process.clock_gettime(Process::CLOCK_REALTIME)")
  refute reads_time_directly?("t = Time.new(2026, 1, 1)")
  refute reads_time_directly?("t = Time.current")
  refute reads_time_directly?("t = Process.clock_gettime(Process::CLOCK_MONOTONIC)")
end

Cybertrain::Test.run!
