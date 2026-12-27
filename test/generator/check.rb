require "json"
require "open3"
require "stringio"
require "tmpdir"
require "cybertrain/cli"
require "cybertrain/cli/packages"
require "cybertrain/test"
require_relative "../../cybertrain/generators/authentication_generator"
require_relative "../support/file_tree"

# `cybertrain check` on what `cybertrain generate authentication` wrote, in
# every mode: an application must not start with a finding in code nobody has
# edited. gen/ and spin.lock are written first, as `cybertrain gen` and
# `cybertrain spin lock` write them, so that it judges those too.
FRAMEWORK = File.expand_path("../..", $LOADED_FEATURES.find { |path| path.end_with?("/cybertrain/cli.rb") })
TMP = File.realpath(Dir.mktmpdir("cybertrain-authentication-check"))
Dir.chdir(TMP)

at_exit do
  Dir.chdir("/")
  FileTree.remove(TMP)
end

# `cybertrain ARGS` in TMP/name: [exit status, stdout, stderr].
def cybertrain(name, *args)
  out, err, status = Open3.capture3("ruby", "-I", FRAMEWORK, "#{FRAMEWORK}/exe/cybertrain", *args, chdir: "#{TMP}/#{name}")
  [status.exitstatus, out, err]
end

# The report of `cybertrain check` on the application name, and its status.
def check(name)
  status, out, err = cybertrain(name, "check", "--format=json", "--strict")
  assert !out.empty?, err
  [status, JSON.parse(out)]
end

def application(name, invite_only, confirmable)
  printed = $stdout
  $stdout = StringIO.new
  Cybertrain::CLI::NewApp.create(name, "{ path = \"#{FRAMEWORK}\" }")
  Cybertrain::Generators::Authentication.generate(name, invite_only, confirmable)
  $stdout = printed
  status, out, err = cybertrain(name, "gen")
  assert status == 0, out + err
  File.write("#{name}/spin.lock", Cybertrain::CLI::Packages.resolve(name).lock_text)
ensure
  $stdout = printed
end

[["plain", false, false], ["invite", true, false], ["confirmable", false, true], ["both", true, true]].each do |name, invite_only, confirmable|
  test "cybertrain check has nothing to say of the generated application (#{name})" do
    application(name, invite_only, confirmable)
    status, report = check(name)
    assert_equal [], report["findings"]
    assert_equal 0, status
    # Every rule ran but those that are off unless asked for.
    assert_equal [], report["skipped"].map { |skip| skip["reason"] }.reject { |reason| reason.start_with?("off unless ") }
  end
end

test "it does read that code: a path helper no route has is a finding" do
  path = "plain/app/controllers/sessions_controller.rb"
  File.write(path, File.read(path).sub("new_session_path", "new_sessoin_path"))
  status, report = check("plain")
  assert_equal 1, status
  assert_equal ["app/controllers/sessions_controller.rb"], report["findings"].map { |finding| finding["file"] }.uniq
end

Cybertrain::Test.run!
