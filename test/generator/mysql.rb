require "tmpdir"
require "cybertrain/cli"
require "cybertrain/test"
require_relative "../../cybertrain/generators/authentication_generator"
require_relative "../support/file_tree"

# What `cybertrain generate authentication` writes otherwise for an application
# on MySQL: the pieces whose SQL, connection or error differs. Nothing here
# touches a database.
TMP = Dir.mktmpdir("cybertrain-authentication-mysql")
Dir.chdir(TMP)

at_exit do
  Dir.chdir("/")
  FileTree.remove(TMP)
end

ENV["CYBERTRAIN_TIMESTAMP"] = "20260925120000"

def read(path)
  File.read(path)
end

test "generate authentication --confirmable on MySQL: the duplicate by class, the race trigger, the first-run lock" do
  Cybertrain::CLI::NewApp.create("store", "{ path = \"../cybertrain\" }", "mysql")
  Cybertrain::Generators::Authentication.generate_with_result("store", true, true)
  user = read("store/app/models/user.rb")
  assert_includes user, "  rescue Cybertrain::DB::UniqueViolation\n    errors.add(:email_address"
  assert_nil user.index("UNIQUE")
  confirmations = read("store/test/controllers/confirmations_controller_test.rb")
  assert_includes confirmations, "CREATE TRIGGER confirmation_race BEFORE UPDATE ON users FOR EACH ROW "
  assert_includes confirmations, "SIGNAL SQLSTATE '23000' SET MYSQL_ERRNO = 1062"
  assert_nil confirmations.index("UPDATE OF email_address")
  setup = read("store/app/controllers/setup_controller.rb")
  assert_includes setup, "SELECT id FROM users LIMIT 1 FOR UPDATE"
  assert_includes setup, "rescue Cybertrain::DB::Deadlock"
  assert_nil setup.index("immediate: true")
  first_run = read("store/test/integration/first_run_test.rb")
  assert_includes first_run, "test \"two first-run setups at once create one account\" do"
end

test "--confirmable over an application on MySQL confirms the users there in MySQL's SQL" do
  Cybertrain::CLI::NewApp.create("grown", "{ path = \"../cybertrain\" }", "mysql")
  Cybertrain::Generators::Authentication.generate_with_result("grown")
  Cybertrain::Generators::Authentication.generate_with_result("grown", false, true)
  migration = read(Dir.glob("grown/db/migrate/*_add_authentication_columns.rb").fetch(0))
  assert_includes migration, "    add_column \"users\", \"confirmed_at\", :datetime\n"
  assert_includes migration, "      dir.up { execute \"UPDATE users SET confirmed_at = COALESCE(created_at, UTC_TIMESTAMP(6)) " \
                             "WHERE confirmed_at IS NULL\" }\n"
  assert_nil migration.index("strftime")
end

test "the generated account test checks the refused deletion by the adapter's own error" do
  sqlite = Cybertrain::Generators::Authentication.accounts_controller_test(false)
  assert_equal sqlite, Cybertrain::Generators::Authentication.accounts_controller_test(false, "sqlite")
  assert_includes sqlite, "      assert_includes log.string, \" ERROR \"\n      assert_includes log.string, \"account not deleted: FOREIGN KEY constraint failed\"\n"
  assert_nil sqlite.index("ForeignKeyViolation")
  mysql = Cybertrain::Generators::Authentication.accounts_controller_test(false, "mysql")
  assert_includes mysql, "      assert_includes log.string, \" ERROR \"\n      assert_includes log.string, \"account not deleted: \"\n" \
                         "      assert_raises(Cybertrain::DB::ForeignKeyViolation) { User.find(ann.id).destroy }\n"
  assert_nil mysql.index("FOREIGN KEY constraint failed")
end

test "the generated user command and first-run test connect to DATABASE_URL's database on MySQL" do
  sqlite = Cybertrain::Generators::Authentication.user_command("shop", true)
  assert_equal sqlite, Cybertrain::Generators::Authentication.user_command("shop", true, false, "sqlite")
  assert_includes sqlite, "Cybertrain::DB.connect(Cybertrain.config.database_path, size: 1)"
  mysql = Cybertrain::Generators::Authentication.user_command("shop", true, false, "mysql")
  assert_includes mysql, "Cybertrain::DB.connect(Cybertrain.config.database_url, size: 1)"
  assert_nil mysql.index("database_path")
  test_sqlite = Cybertrain::Generators::Authentication.first_run_test("shop")
  assert_equal test_sqlite, Cybertrain::Generators::Authentication.first_run_test("shop", "sqlite")
  assert_includes test_sqlite, "Cybertrain::DB.connect(Cybertrain.config.database_path, size: Cybertrain.config.pool_size)"
  test_mysql = Cybertrain::Generators::Authentication.first_run_test("shop", "mysql")
  assert_includes test_mysql, "Cybertrain::DB.connect(Cybertrain.config.database_url, size: Cybertrain.config.pool_size)"
  assert_nil test_mysql.index("database_path")
end

test "the generated account test makes its notes table in the adapter's DDL" do
  sqlite = Cybertrain::Generators::Authentication.accounts_controller_test(false)
  assert_includes sqlite, "      c.execute(\"CREATE TABLE account_notes (id INTEGER PRIMARY KEY, user_id INTEGER NOT NULL REFERENCES users (id))\")\n"
  mysql = Cybertrain::Generators::Authentication.accounts_controller_test(true, "mysql")
  assert_includes mysql, "      c.execute(\"CREATE TABLE account_notes (id BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY, " \
                         "user_id BIGINT NOT NULL, FOREIGN KEY (user_id) REFERENCES users (id)) ENGINE=InnoDB\")\n"
  assert_nil mysql.index("INTEGER PRIMARY KEY")
  assert_nil mysql.index("@NOTES_TABLE@")
end

test "the generated lockout UPDATE sets the lock first on MySQL, which assigns left to right" do
  sqlite = Cybertrain::Generators::Authentication.user_model("shop")
  assert_equal sqlite, Cybertrain::Generators::Authentication.user_model("shop", false, "sqlite")
  assert_includes sqlite, "    User.where(id: id).update_all_sql(count + \", \" + lock, [limit, limit, ends])\n"
  mysql = Cybertrain::Generators::Authentication.user_model("shop", true, "mysql")
  assert_includes mysql, "    User.where(id: id).update_all_sql(lock + \", \" + count, [limit, ends, limit])\n"
  assert_nil mysql.index("@COUNT_UPDATE@")
end

Cybertrain::Test.run!
