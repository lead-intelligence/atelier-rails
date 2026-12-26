# Changelog

## 0.4.0

A migration that changes a column in SQLite keeps the rows that name its table. Rails 8.1 drops the old
copy of the table with the foreign keys on, so `on_delete: :cascade` deleted those rows, and `:nullify`
emptied their column, with no error.

## 0.3.0

`atelier:roles` lists the roles Atelier can give a person: each person the app names in
`atelier.people` that its users can be, by a yes-or-no column of that name (`staff`) or by `role`.
`atelier:access` gives that `ROLE`, and no longer takes `ADMIN`: name `admin` in `atelier.people` to
give it.

## 0.2.0

`User.create_atelier_person!`: an account like one of the accounts to try with, with its own email,
name and password, for a simulated person.

## 0.1.0

The first version: the error feed and reports, the business feed, the staging sign-in link and the
account tasks, taken from rails-template.
