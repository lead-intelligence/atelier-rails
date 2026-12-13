ActiveRecord::Schema[8.1].define do
  create_table :users do |t|
    t.string :name, null: false
    t.string :email_address, null: false, index: { unique: true }
    t.string :password_digest, null: false
    t.string :role
    t.boolean :admin, default: false, null: false
    t.datetime :confirmed_at
    t.timestamps
  end

  create_table :sessions do |t|
    t.references :user, null: false
    t.timestamps
  end

  create_table :solid_errors do |t|
    t.text :exception_class, null: false
    t.text :message, null: false
    t.text :severity, null: false
    t.text :source
    t.datetime :resolved_at
    t.string :fingerprint, limit: 64, null: false, index: { unique: true }
    t.timestamps
  end

  create_table :solid_errors_occurrences do |t|
    t.references :error, null: false
    t.text :backtrace
    t.json :context
    t.timestamps
    t.index [ :error_id, :created_at ]
  end
end
