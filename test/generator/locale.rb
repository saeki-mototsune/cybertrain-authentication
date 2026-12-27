require "open3"
require "rbconfig"
require "tmpdir"
require "cybertrain/test"
require "cybertrain/cli"
require_relative "../support/file_tree"

# An application's sources are UTF-8, whatever the locale says: the command
# itself, exe/cybertrain, run where the locale's encoding is US-ASCII, reads
# and edits routes and a layout that hold Japanese.
PACKAGE_ROOT = File.expand_path("../..", __dir__)
FRAMEWORK = File.expand_path("../..", $LOADED_FEATURES.find { |path| path.end_with?("/cybertrain/cli.rb") })
TMP = File.realpath(Dir.mktmpdir("cybertrain-authentication-locale"))
POSIX = { "LANG" => "C", "LC_ALL" => "POSIX", "LC_CTYPE" => nil, "RUBYOPT" => nil }.freeze

at_exit { FileTree.remove(TMP) }

ROUTES = <<~RUBY
  # ルーティング（日本語のコメント）
  Cybertrain::Routes.draw do
    # トップページ
    root "articles#index" # ホーム
    # jobs_page "/admin/jobs", before_action: :require_admin
  end
RUBY

# `cybertrain ARGS` in dir, under the POSIX locale; what it printed.
def cybertrain(dir, *args)
  out, status = Open3.capture2e(POSIX, RbConfig.ruby, "-I", FRAMEWORK, "#{FRAMEWORK}/exe/cybertrain", *args, chdir: dir)
  assert status.success?, "exit #{status.exitstatus}:\n#{out}"
  out
end

test "under LANG=C and LC_ALL=POSIX the generator reads Japanese in routes, a layout and a locale" do
  cybertrain(TMP, "new", "blog", "--path", FRAMEWORK, "--skip-spin")
  app = "#{TMP}/blog"
  File.write("#{app}/spin.toml", "cybertrain-authentication = { path = \"#{PACKAGE_ROOT}\" }\n", mode: "a")
  File.write("#{app}/config/routes.rb", ROUTES)
  layout = "#{app}/app/views/layouts/application.html.erb"
  File.write(layout, File.read(layout).sub("<body>", "<body>\n    <!-- 共通のレイアウト -->"))
  File.write("#{app}/config/locales/ja.yml", "ja:\n  hello: \"こんにちは\"\n")

  out = cybertrain(app, "generate", "authentication", "--confirmable")
  refute out.include?("Encoding"), out

  routes = File.read("#{app}/config/routes.rb")
  assert_includes routes, "# ルーティング（日本語のコメント）\n"
  assert_includes routes, "  root \"articles#index\" # ホーム\n"
  assert_includes routes, "  resource :session, only: [:new, :create, :destroy]\n"
  # The edit that stripped each line: the jobs page drawn from its comment.
  assert_includes routes, "  jobs_page \"/admin/jobs\", before_action: :require_admin, skip_before_action: :require_authentication\n"
  assert_includes File.read(layout), "<!-- 共通のレイアウト -->"
end

Cybertrain::Test.run!
