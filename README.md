# atelier-rails

Connects a Rails app to Atelier, the platform that builds and runs it. It is a Rails engine: the app
mounts it, says who its users are and what its business counts, and Atelier can reach it.

| What | Where |
|---|---|
| The app's errors, read by Atelier | `GET /error_feed` |
| Each new error, told to Atelier as it happens | `Atelier::ErrorReportJob` |
| The business's weekly numbers | `GET /business_feed` |
| A sign-in link with no password, on staging only | `GET /atelier/enter` |
| The owner's account, the accounts to try with, the roles, and access for a person | `bin/rails atelier:owner`, `atelier:people`, `atelier:roles`, `atelier:access` |
| Migrations that keep the rows other tables have | `Atelier::KeepChildren` |
| A simulated person's account, like one of the accounts to try with | `User.create_atelier_person!` |

## Install

It needs Rails 8.1, [Solid Errors](https://github.com/fractaledmind/solid_errors) and the sign-in of
`bin/rails generate authentication`.

```ruby
# Gemfile
gem "atelier-rails", github: "lead-intelligence/atelier-rails", tag: "v0.4.0"

# config/routes.rb
mount Atelier::Engine => "/"

# app/models/user.rb
class User < ApplicationRecord
  include Atelier::Account

  scope :able_to_sign_in, -> { where.not(confirmed_at: nil) }
end

# app/models/business_metrics.rb
class BusinessMetrics < Atelier::Metrics
  def self.weekly
    [ Weekly.new(key: :bookings, measure: ->(week) { Booking.where(starts_at: week).count }) ]
  end
end
```

`users` has `name`, `email_address`, `password_digest` and `confirmed_at`. The error feed reads the last
time of each error through an index, which the app adds:

```ruby
add_index :solid_errors_occurrences, [ :error_id, :created_at ]
```

## Settings

| Credential | Or in the environment | For | Without it |
|---|---|---|---|
| `error_feed_token` | `ERROR_FEED_TOKEN` | `Authorization: Bearer` of both feeds | they answer 404 |
| `peronix.errors_url`, `peronix.errors_token` (read in production only) | `PERONIX_ERRORS_URL`, `PERONIX_ERRORS_TOKEN` | where each new error is told | nobody is told |
| | `ATELIER_ENTER_KEY` | signs the staging sign-in links; with it the app sends no email | `/atelier/enter` answers 404 |

Never set `ATELIER_ENTER_KEY` in production: whoever has it signs in as anyone.

## Accounts

`Atelier::Account` gives `User` what the tasks and the sign-in link use. The app redefines what does not
fit its users: `create_atelier_owner!`, `give_atelier_access!`, `atelier_roles`, `create_atelier_person!`, `atelier_people`,
`from_atelier_token` and `atelier_label`.

- `atelier:owner` takes `EMAIL` and `PASSWORD` from the environment, and exits 3, changing nothing, when
  the account exists.
- `atelier:people` prints `email<TAB>label`, the owner first: the oldest account outside `demo.test`. The
  demo accounts come after. The app's seeds make them with `User.demo_account!("seller", name: "Sam")`,
  and the label is `atelier.people.seller` in the app's locales, or the name.
- `atelier:roles` prints `key<TAB>label`, the roles Atelier offers when it gives a person access: each
  person the app names in `atelier.people` that its users can be. A role is a yes-or-no column of that
  name, such as `staff` or `admin`, or a value of a `role` column. The owner is `owner`, in this gem's
  locales.
- `atelier:access` takes `EMAIL`, `NAME` and `ROLE`, finds or makes the account, and prints a link to
  choose its password. A blank value keeps what the account has; a role is given, never taken away.
- `User.create_atelier_person!(like:, email:, name:, password:)` makes an account like the one whose
  email is `like` (a copy of its columns, such as the role), with its own email, name and password,
  confirmed. Without `like` it is a plain account. Doppel calls it in a copy of the app, once for each
  simulated person, with `like` set to one of the accounts `atelier:people` lists. An app whose
  accounts need more than their own columns, such as a membership, redefines it.

The link's token is a payload, a dot and a signature. The payload is the JSON `email` and `exp` (Unix
seconds) in base64url with no padding; the signature is its hex HMAC-SHA256 with `ATELIER_ENTER_KEY`.

## Business numbers

Each metric has a `key`, a `measure` that takes a range of times and returns a whole number, a `unit`
(`:count`, or `:money` in cents with its `currency`) and which way is `better` (`:up` or `:down`). The
feed sends the last five whole weeks, Monday to Sunday, the oldest first, in `BusinessMetrics.time_zone`
(the app's zone unless the app redefines it).

The label is `business_metrics.<key>` in the app's locales. A missing label, more than eight metrics, or
a measure that returns anything but an Integer raises: no record ever leaves the app.

## Errors

`GET /error_feed?since=ID` answers at most 100 occurrences after `ID`, with `next_cursor` and `more`. An
occurrence says what the error is, where in the app's code, and the route pattern; never params, cookies,
headers, raw paths or user ids. Both feeds take 60 requests a minute.

A new error, or one that comes back after it was resolved, is posted in the same shape. A refusal or a
network failure is tried again, up to 10 times.

## Migrations

SQLite changes a column (`change_column`, `change_column_null`, `remove_column`, `rename_column`, a new
foreign key or check) by copying its table and dropping the old one. Rails 8.1 does it with the foreign
keys on, so `on_delete` ran on every row that named the table: `:cascade` deleted them, `:nullify` emptied
them. With this gem a migration runs with the foreign keys off, and nothing is lost.

So `on_delete` does not run in a migration. One that deletes rows deletes those that name them too, or it
fails and changes nothing.

## Testing an app

`require "atelier/test_helper"` gives `Atelier::TestHelper`, with `atelier_token` and
`with_atelier_enter_key`.

## Development

`bundle exec rake` runs RuboCop and the tests, with 100% line and branch coverage, against the small app
in `test/dummy`. To release, change `lib/atelier/version.rb` and `CHANGELOG.md`, and push the tag `vX.Y.Z`.

MIT license.
