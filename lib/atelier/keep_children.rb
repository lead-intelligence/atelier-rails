module Atelier
  # SQLite changes a column by copying its table and dropping the old one, and
  # a dropped table fires `on_delete`: the rows that name it are deleted, or
  # lose it. Rails turns the foreign keys off for that, but inside the
  # migration's transaction, where SQLite ignores it. So they go off before
  # the transaction, and the migration fails, changing nothing, when it leaves
  # a row that names one that is gone.
  module KeepChildren
    class LostParent < StandardError; end

    private

    def ddl_transaction(migration)
      return super unless use_transaction?(migration)

      connection.disable_referential_integrity do
        super(migration) do
          before = lost_parents
          yield
          lost = lost_parents - before
          raise LostParent, "Rows of #{lost.map(&:first).uniq.sort.join(", ")} name a row that is gone. Delete them in the migration too: on_delete does not run in one." if lost.any?
        end
      end
    end

    # The rows that name one that is gone: their table, their id and the table they name.
    def lost_parents
      connection.select_rows("PRAGMA foreign_key_check").map { |row| row.first(3) }
    end
  end
end
