require "test_helper"

class Atelier::KeepChildrenTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  setup do
    db.create_table(:clients) { |t| t.string :name }
    db.create_table(:bookings) { |t| t.references :client, foreign_key: { on_delete: :cascade } }
    db.create_table(:notes) { |t| t.references :client, foreign_key: { on_delete: :nullify } }
    db.execute("INSERT INTO clients (id, name) VALUES (1, 'Ana'), (2, 'Luz')")
    db.execute("INSERT INTO bookings (client_id) VALUES (1), (2)")
    db.execute("INSERT INTO notes (client_id) VALUES (1)")
  end

  teardown do
    %i[bookings notes clients].each { |table| db.drop_table(table) }
    ActiveRecord::Base.connection_pool.schema_migration.delete_all_versions
  end

  test "a migration that changes a column keeps the rows that name its table" do
    migrate { change_column_null :clients, :name, false }

    assert_equal [ 1, 2 ], db.select_values("SELECT client_id FROM bookings ORDER BY id")
    assert_equal [ 1 ], db.select_values("SELECT client_id FROM notes")
    assert_equal 1, db.select_value("PRAGMA foreign_keys")
  end

  test "a migration that deletes a row and forgets the ones that name it changes nothing" do
    error = assert_raises(StandardError) { migrate { execute "DELETE FROM clients WHERE id = 1" } }

    assert_match(/Rows of bookings, notes name a row that is gone/, error.message)
    assert_equal 2, db.select_value("SELECT COUNT(*) FROM clients")
    assert_equal 1, db.select_value("PRAGMA foreign_keys")
  end

  test "a row that was lost before the migration does not stop it" do
    db.disable_referential_integrity { db.execute("INSERT INTO bookings (client_id) VALUES (9)") }

    migrate { rename_column :clients, :name, :title }

    assert_equal 3, db.select_value("SELECT COUNT(*) FROM bookings")
  end

  test "a migration with no transaction runs as Rails runs it" do
    migrate(transaction: false) { execute "DELETE FROM clients WHERE id = 1" }

    assert_equal [ 2 ], db.select_values("SELECT client_id FROM bookings")
  end

  private

  def db = ActiveRecord::Base.connection

  def migrate(transaction: true, &change)
    migration = Class.new(ActiveRecord::Migration[8.1]) do
      disable_ddl_transaction! unless transaction
      define_method(:up, &change)
    end.new("Change", 1)
    pool = ActiveRecord::Base.connection_pool
    pool.schema_migration.create_table
    ActiveRecord::Migration.suppress_messages do
      ActiveRecord::Migrator.new(:up, [ migration ], pool.schema_migration, pool.internal_metadata).migrate
    end
  end
end
