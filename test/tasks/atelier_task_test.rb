require "test_helper"
require "rake"

class AtelierTaskTest < ActiveSupport::TestCase
  setup do
    Rails.application.load_tasks unless Rake::Task.task_defined?("atelier:owner")
    @task = Rake::Task["atelier:owner"]
    @task.reenable
    Rake::Task["atelier:people"].reenable
    Rake::Task["atelier:access"].reenable
    Rake::Task["atelier:roles"].reenable
  end

  test "makes the owner's account, confirmed, that signs in with the password" do
    with_env("EMAIL" => "owner@atelier.test", "PASSWORD" => "a-long-password") { @task.invoke }

    user = User.find_by!(email_address: "owner@atelier.test")
    assert user.confirmed_at
    assert user.authenticate("a-long-password")
  end

  test "exits 3 and changes nothing when the account exists" do
    user = User.create!(name: "Ana", email_address: "owner@atelier.test", password: "the-old-password",
      confirmed_at: Time.current)

    error = assert_raises(SystemExit) do
      with_env("EMAIL" => "owner@atelier.test", "PASSWORD" => "a-long-password") { @task.invoke }
    end

    assert_equal 3, error.status
    assert user.reload.authenticate("the-old-password")
    assert_equal "Ana", user.name
  end

  test "people lists who a tester can sign in as, the owner first, one email<TAB>label per line" do
    owner = User.create!(name: "Owner", email_address: "owner@atelier.test", password: "a-long-password", confirmed_at: Time.current)
    User.demo_account!("seller", name: "Sam")
    User.demo_account!("cashier", name: "Cleo")

    I18n.backend.store_translations(I18n.default_locale, atelier: { people: { seller: "Vendedor" } })
    output, = capture_io { Rake::Task["atelier:people"].invoke }

    assert_equal [
      "#{owner.email_address}\t#{I18n.t("atelier.people.owner")}",
      "seller@#{User::DEMO_DOMAIN}\tVendedor",
      "cashier@#{User::DEMO_DOMAIN}\tCleo"
    ], output.lines(chomp: true)
  ensure
    I18n.reload!
  end

  test "access makes a confirmed account and prints only the link to choose its password" do
    output, = capture_io do
      with_env("EMAIL" => "Ana@Atelier.test", "NAME" => "Ana", "ROLE" => "") { Rake::Task["atelier:access"].invoke }
    end

    user = User.find_by!(email_address: "ana@atelier.test")
    assert_equal "Ana", user.name
    assert user.confirmed_at
    assert_equal 1, output.lines.size
    assert_match %r{\Ahttp://example.com/passwords/[^/]+/edit\n\z}, output
    assert_equal user, User.find_by_password_reset_token(output.split("/")[-2])
  end

  test "access to an account that exists keeps its name and password, and confirms it" do
    user = User.create!(name: "Ana", email_address: "ana@atelier.test", password: "the-old-password")

    output, = capture_io { with_env("EMAIL" => "ana@atelier.test", "NAME" => nil) { Rake::Task["atelier:access"].invoke } }

    user.reload
    assert_equal "Ana", user.name
    assert user.confirmed_at
    assert user.authenticate("the-old-password")
    assert_equal user, User.find_by_password_reset_token(output.split("/")[-2])
  end

  test "roles lists each person the app names that its users can be, one key<TAB>label per line" do
    I18n.backend.store_translations(I18n.default_locale, atelier: { people: { admin: "Administrador", seller: "Vendedor" } })

    output, = capture_io { Rake::Task["atelier:roles"].invoke }

    assert_equal [ "owner\t#{I18n.t("atelier.people.owner")}", "admin\tAdministrador", "seller\tVendedor" ], output.lines(chomp: true)
  ensure
    I18n.reload!
  end

  test "roles of an app whose users have no role are their yes-or-no columns the app names" do
    I18n.backend.store_translations(I18n.default_locale, atelier: { people: { admin: "Administrador", seller: "Vendedor" } })

    output, = capture_io { without_role { Rake::Task["atelier:roles"].invoke } }

    assert_equal [ "admin\tAdministrador" ], output.lines(chomp: true)
  ensure
    I18n.reload!
  end

  test "access gives the role, as its role or its yes-or-no column" do
    capture_io { with_env("EMAIL" => "ana@atelier.test", "NAME" => "Ana", "ROLE" => "seller") { Rake::Task["atelier:access"].invoke } }
    Rake::Task["atelier:access"].reenable
    capture_io { with_env("EMAIL" => "ana@atelier.test", "NAME" => nil, "ROLE" => "admin") { Rake::Task["atelier:access"].invoke } }

    user = User.find_by!(email_address: "ana@atelier.test")
    assert_equal [ "seller", true ], [ user.role, user.admin ]
  end

  test "access refuses a role this app's users cannot have, and makes nothing" do
    error = nil
    _, said = capture_io do
      error = assert_raises(SystemExit) { with_env("EMAIL" => "ana@atelier.test", "NAME" => "Ana", "ROLE" => "seller") { without_role { Rake::Task["atelier:access"].invoke } } }
    end

    assert_equal 1, error.status
    assert_equal "this app has no role seller\n", said
    assert_not User.exists?(email_address: "ana@atelier.test")
  end

  test "access says what the account lacks, and makes nothing" do
    error = nil
    _, said = capture_io do
      error = assert_raises(SystemExit) { with_env("EMAIL" => "ana@atelier.test", "NAME" => nil) { Rake::Task["atelier:access"].invoke } }
    end

    assert_equal 1, error.status
    assert_match I18n.t("errors.messages.blank"), said
    assert_not User.exists?(email_address: "ana@atelier.test")
  end

  private

  def without_role
    User.define_singleton_method(:column_names) { super() - [ "role" ] }
    yield
  ensure
    User.singleton_class.remove_method(:column_names)
  end
end
