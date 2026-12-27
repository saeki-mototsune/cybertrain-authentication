require "tmpdir"
require "cybertrain/cli"
require "cybertrain/test"
require_relative "../../cybertrain/generators/authentication_generator"
require_relative "../support/file_tree"

# `cybertrain generate authentication` after `generate attachment`, whose test
# was written for forms anybody could send. The other order is CyberTrain's to
# test: there `generate attachment` writes the sign-in.
TMP = Dir.mktmpdir("cybertrain-authentication-attachment")
Dir.chdir(TMP)

at_exit do
  Dir.chdir("/")
  FileTree.remove(TMP)
end

ENV["CYBERTRAIN_TIMESTAMP"] = "20260925120000"

def read(path)
  File.read(path)
end

def count_of(text, piece)
  n = 0
  at = text.index(piece)
  until at.nil?
    n += 1
    at = text.index(piece, at + piece.size)
  end
  n
end

test "authentication generated after the attachment adds the sign-in to its test" do
  Cybertrain::CLI::NewApp.create("guild", "{ path = \"../cybertrain\" }")
  Cybertrain::CLI::Scaffold.generate("guild", "product", ["name:string"])
  Cybertrain::CLI::Attachment.generate("guild", "product", "photo", true)
  path = "guild/test/integration/product_photo_attachment_test.rb"
  refute read(path).include?("sign_in_as"), "no sign-in before authentication"
  File.write("guild/test/integration/notes_attachment_test.rb", "# written by hand\n")
  Cybertrain::Generators::Authentication.generate("guild")
  spec = read(path)
  assert_includes spec, "  setup do\n    # A user signed in through the form: the controller's actions need one.\n" \
                        "    sign_in_as users(:one)\n" \
                        "    # Uploaded files land here, not in storage/uploads.\n"
  assert_equal 1, count_of(spec, "sign_in_as")
  assert_equal "# written by hand\n", read("guild/test/integration/notes_attachment_test.rb")
  Cybertrain::Generators::Authentication.generate("guild")
  assert_equal spec, read(path)
end

Cybertrain::Test.run!
