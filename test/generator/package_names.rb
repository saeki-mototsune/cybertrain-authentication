require "cybertrain/test"
require "cybertrain/cli"
require "cybertrain/cli/generator_gems"
require "cybertrain/cli/package_migration"

# CyberTrain holds names of this package as data, since it cannot read the
# package: the catalog from which `cybertrain generate authentication` names
# the package to an application that does not have it. This holds that to what
# the package is.
ROOT = File.expand_path("../..", __dir__)
Catalog = Cybertrain::FeatureCatalog
PACKAGE = "cybertrain-authentication"

# Whether the release a catalog row names may stand beside spin.toml's
# version. The catalog may be behind: a version is bumped here before there is
# a release for CyberTrain to name. It may not be ahead.
def release_not_newer?(ref, version)
  ref.match?(/\Av\d+\.\d+\.\d+\z/) && Gem::Version.new(ref.delete_prefix("v")) <= Gem::Version.new(version)
end

test "a release of the catalog newer than spin.toml's version does not pass" do
  assert release_not_newer?("v0.1.0", "0.1.0")
  assert release_not_newer?("v0.9.0", "0.10.0")
  assert !release_not_newer?("v0.1.1", "0.1.0")
  assert !release_not_newer?("v0.10.0", "0.9.0")
  assert !release_not_newer?("main", "0.1.0")
end

test "the catalog has the package's release and its generators, which are not the framework's" do
  toml = File.read(File.join(ROOT, "spin.toml"))
  assert_equal PACKAGE, toml[/^name = "([^"]+)"/, 1]
  version = toml[/^version = "([^"]+)"/, 1]
  row = Catalog::PACKAGES.find { |one| one[0] == PACKAGE }
  assert_equal [PACKAGE, "https://github.com/saeki-mototsune/cybertrain-authentication"], row[0, 2]
  assert release_not_newer?(row[2], version), "the catalog names #{row[2]}, spin.toml has #{version}"
  names = Dir.glob("*_generator.rb", base: File.join(ROOT, "cybertrain/generators")).map { |file| file.delete_suffix("_generator.rb") }
  assert_equal ["authentication"], names
  assert_equal names, Catalog::GENERATORS.select { |one| one[1] == PACKAGE }.map { |one| one[0] }
  assert_equal [], names & Cybertrain::CLI::GENERATOR_NAMES
end

# The README names this version's release, which the catalog names later: it
# cannot before the release is there.
test "the README has the command the framework prints, for this version's release" do
  row = Catalog::PACKAGES.find { |one| one[0] == PACKAGE }
  version = File.read(File.join(ROOT, "spin.toml"))[/^version = "([^"]+)"/, 1]
  command = Catalog.add_command(PACKAGE)
  assert command.end_with?(" --ref #{row[2]}")
  assert_includes File.read(File.join(ROOT, "README.md")), "#{command.delete_suffix(row[2])}v#{version}\n"
end

# A generator and nothing else: no subsystem, no line for gen, and nothing for
# `cybertrain update` to add to an application that has its authentication.
test "no program, no gen and no update asks for the package" do
  assert_equal [], Catalog::ROWS.select { |one| one[6] == PACKAGE }
  assert_equal [], Dir.glob("cybertrain/**/*.rb", base: ROOT).reject { |path| path.start_with?("cybertrain/generators/") }
  assert_equal [], Cybertrain::CLI::PackageMigration::MOVES.select { |move| Catalog.package_of(move[0]) == PACKAGE }
end

Cybertrain::Test.run!
