require "cybertrain/cli"
require "cybertrain/cli/generator_gems"

# `cybertrain generate authentication ARGS` in the current directory, as the
# command runs it for an application that depends on this package: this
# package's generator, whatever generator of that name the CyberTrain at hand
# has itself (a release before 0.7.0 has one, and its command runs that).
#
#   GenerateCommand.run(["--confirmable"])      in this process: the exit status
#   ruby -I CYBERTRAIN test/support/command.rb ARGS     in one of its own
module GenerateCommand
  FILE = File.expand_path("../../cybertrain/generators/authentication_generator.rb", __dir__)

  def self.run(args)
    gems = Cybertrain::CLI::GeneratorGems
    found = gems::InPackage.new("authentication", FILE, "cybertrain-authentication")
    gems.run_found(found, args, false)
  rescue Cybertrain::CLI::InvalidArgument => e
    puts "error: #{e.message}"
    1
  end
end

if $PROGRAM_NAME == __FILE__
  # As exe/cybertrain has it, whatever the locale says.
  Encoding.default_external = Encoding::UTF_8
  exit(GenerateCommand.run(ARGV))
end
