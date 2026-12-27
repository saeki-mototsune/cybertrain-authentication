# `cybertrain generate authentication`: email-and-password sign-in for an
# application that depends on this package. The command finds it there and
# runs it under Ruby: no program compiles it, and nothing the application
# compiles needs this package. authentication/files.rb says what it writes
# and edits.
require "cybertrain/cli/generator_base"
require_relative "authentication/files"

class Cybertrain::Generators::AuthenticationGenerator < Cybertrain::Generators::Base
  USAGE = "usage: cybertrain generate authentication [--invite-only] [--confirmable] [--force]"

  # What `--help` prints; a refusal prints USAGE alone.
  usage <<~TEXT
    #{USAGE}
      Add email-and-password sign-in to the application in the current
      directory: users and sessions tables, User and Session models,
      the Authentication concern (included into ApplicationController),
      SessionsController and RegistrationsController with their views
      (their texts in the bundled en and ja dictionaries), the routes,
      the jobs page behind require_admin, and tests. `./NAME user
      EMAIL` creates a user (password from stdin), `./NAME user:admin
      EMAIL` makes one an admin, `user:unadmin EMAIL` takes it back
      (lib/tasks/user.rake).
      --invite-only: no sign-up page. The first user is created with
      the user command, or at /setup, which answers only to this
      machine, only with the one-time token the server's boot warning
      prints, and only while no user exists (NAME_SETUP_OPEN=1 lifts
      the address check).
      --confirmable: a new account confirms its address by mail
      before it can sign in (a form sends the link again), and a new
      address on the account page takes effect once its own link is
      opened. Users the user command or /setup creates are confirmed.
      Run again over an application generated before (by 0.4, or
      without --confirmable), it writes the missing files and a
      migration with the missing columns, and prints a diff for each
      file it would change, to apply by hand (patch -p1 applies them).
      --force: overwrite those files instead (and replace 0.4's
      authentication block in ApplicationController, unless edited).
  TEXT

  def generate
    refuse USAGE unless (args - ["--invite-only", "--confirmable"]).empty?

    invite_only = args.include?("--invite-only")
    confirmable = args.include?("--confirmable")
    result = Cybertrain::Generators::Authentication.generate_with_result(root, invite_only, confirmable, force?)
    report(result, invite_only, confirmable)
  end

  private

  # What it prints after its files: the diffs it did not apply, the next
  # steps, and the diffs' warnings once more.
  def report(result, invite_only, confirmable)
    result.manual.each { |diff| puts diff }
    puts ""
    puts "next:"
    puts "  cybertrain db migrate"
    if invite_only
      app = Cybertrain::CLI::Build.app_name(root)
      puts "  cybertrain server      # then open the /setup?token=... link it prints, on this machine (or: spin run #{app} -- user EMAIL)"
    else
      puts "  cybertrain server      # then open /sign_up"
    end
    puts "  cybertrain test        # test/controllers/sessions_controller_test.rb and the other authentication tests among the others"
    base_url_env = Cybertrain::Generators::Authentication.base_url_env(Cybertrain::CLI::Build.app_name(root))
    mails = confirmable ? "password reset and confirmation mails" : "password reset mails"
    puts "  # #{mails}: set #{base_url_env} and CYBERTRAIN_SMTP_* (config/app.rb, Cybertrain::Config)"
    unless result.manual.empty?
      # The warnings above a diff (with --confirmable, what the sessions
      # and registrations controllers leave out until theirs is
      # applied), once more at the end.
      result.manual.each do |diff|
        lines = diff.lines
        next if lines.size < 2 || !lines[1].start_with?("IMPORTANT: ")

        path = lines[0].delete_prefix("manual  ")
        path = path[0, path.index(":").to_i].to_s
        puts "IMPORTANT: #{path}: #{lines[1].strip.delete_prefix("IMPORTANT: ")}"
      end
      puts ""
      puts "next: apply the diffs above, or re-run with --force for files you never edited"
      puts "  # the app may not build until these diffs are applied: the files written now need them"
    end
    nil
  end
end
