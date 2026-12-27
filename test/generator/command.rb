require "stringio"
require "tmpdir"
require "cybertrain/test"
require "cybertrain/cli"
require "cybertrain/cli/generator_gems"
require_relative "../support/file_tree"

# `cybertrain generate authentication` in an application that depends on this
# package: the command finds the generator there, gives it the options and
# prints its help. What it writes is authentication.rb's, beside this file.
PACKAGE_ROOT = File.expand_path("../..", __dir__)
USAGE = "usage: cybertrain generate authentication [--invite-only] [--confirmable] [--force]"
TMP = Dir.mktmpdir("cybertrain-authentication-command")

at_exit { FileTree.remove(TMP) }

# What the block prints.
def capture
  before = $stdout
  $stdout = StringIO.new
  yield
  $stdout.string
ensure
  $stdout = before
end

# A new application that depends on this package.
def shop(name)
  capture { Dir.chdir(TMP) { Cybertrain::CLI::NewApp.create(name, "{ path = \"../cybertrain\" }") } }
  toml = "#{TMP}/#{name}/spin.toml"
  File.write(toml, "#{File.read(toml)}cybertrain-authentication = { path = \"#{PACKAGE_ROOT}\" }\n")
  "#{TMP}/#{name}"
end

# [exit status, what it printed]
def command(root, *args)
  status = nil
  out = capture { Dir.chdir(root) { status = Cybertrain::CLI::GeneratorGems.run(["generate", "authentication"] + args) } }
  [status, out]
end

test "the command finds the generator in the package, and gives it its options" do
  root = shop("found")
  status, out = command(root, "--invite-only", "--confirmable")
  assert_equal 0, status
  assert File.exist?("#{root}/app/controllers/setup_controller.rb")
  assert File.exist?("#{root}/app/controllers/confirmations_controller.rb")
  assert_includes out, "\nnext:\n  cybertrain db migrate\n" \
                       "  cybertrain server      # then open the /setup?token=... link it prints, on this machine (or: spin run found -- user EMAIL)\n"
  assert out.end_with?("  # password reset and confirmation mails: set FOUND_BASE_URL and CYBERTRAIN_SMTP_* (config/app.rb, Cybertrain::Config)\n"), out
  # An edited file is left alone, and overwritten with --force.
  path = "#{root}/app/models/session.rb"
  written = File.read(path)
  File.write(path, "# mine\n#{written}")
  status, out = command(root, "--invite-only", "--confirmable")
  assert_equal 0, status
  assert_includes out, "\nmanual  app/models/session.rb: apply this diff by hand, or re-run with --force to overwrite the file\n"
  assert_equal "# mine\n#{written}", File.read(path)
  status, out = command(root, "--invite-only", "--confirmable", "--force")
  assert_equal 0, status
  assert_includes out, "force  app/models/session.rb\n"
  assert_equal written, File.read(path)
end

test "--help says what it does, and writes nothing" do
  root = shop("helped")
  status, out = command(root, "--help")
  assert_equal 0, status
  assert out.start_with?("#{USAGE}\n"), out
  ["--invite-only: ", "--confirmable: ", "--force: "].each { |option| assert_includes out, "\n  #{option}" }
  refute File.exist?("#{root}/app/models/user.rb")
end

test "another argument is refused with the usage, before anything is written" do
  root = shop("refused")
  ["now", "--confirm"].each do |argument|
    assert_equal [1, "error: #{USAGE}\n"], command(root, argument)
  end
  refute File.exist?("#{root}/app/models/user.rb")
end

Cybertrain::Test.run!
