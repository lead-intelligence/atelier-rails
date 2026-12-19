require "test_helper"

class AccountTest < ActiveSupport::TestCase
  test "a person is an account like the one given, with their own email, name and password" do
    seller = User.demo_account!("seller", name: "Sam")
    seller.update!(role: "seller", admin: true)

    person = User.create_atelier_person!(like: seller.email_address, email: "Lena@Doppel.test", name: "Lena", password: "a-long-password")

    assert_equal [ "lena@doppel.test", "Lena", "seller", true ], [ person.email_address, person.name, person.role, person.admin ]
    assert person.confirmed_at
    assert person.authenticate("a-long-password")
    assert_equal "Sam", seller.reload.name
  end

  test "a person like no one is a plain account that signs in" do
    person = User.create_atelier_person!(email: "lena@doppel.test", name: "Lena", password: "a-long-password")

    assert_equal [ "Lena", nil, false ], [ person.name, person.role, person.admin ]
    assert person.confirmed_at
    assert person.authenticate("a-long-password")
  end

  test "a person like an account the app does not have is refused, and nothing is made" do
    assert_raises(ActiveRecord::RecordNotFound) do
      User.create_atelier_person!(like: "nobody@demo.test", email: "lena@doppel.test", name: "Lena", password: "a-long-password")
    end
    assert_not User.exists?(email_address: "lena@doppel.test")
  end
end
