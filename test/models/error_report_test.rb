require "test_helper"

class ErrorReportTest < ActiveSupport::TestCase
  test "in production, the address and token Atelier writes into the credentials win over the environment" do
    sent = stub_request(:post, "https://atelier.example/errors").with(headers: { "Authorization" => "Bearer credentials-token" })

    with_credentials(errors_url: "https://atelier.example/errors", errors_token: "credentials-token") do
      in_environment("production") { Atelier::ErrorReport.deliver({ id: 1 }) }
    end

    assert_requested sent
  end

  test "outside production the credentials are never read, so a test reports nothing" do
    with_credentials(errors_url: "https://atelier.example/errors", errors_token: "credentials-token") do
      assert_not Atelier::ErrorReport.configured?
    end
  end

  test "without credentials the environment stands in" do
    sent = stub_request(:post, "http://env.example/errors").with(headers: { "Authorization" => "Bearer env-token" })

    with_env("PERONIX_ERRORS_URL" => "http://env.example/errors", "PERONIX_ERRORS_TOKEN" => "env-token") do
      in_environment("production") { Atelier::ErrorReport.deliver({ id: 1 }) }
    end

    assert_requested sent
  end

  test "it is set up only with both an address and a token" do
    url, token = "PERONIX_ERRORS_URL", "PERONIX_ERRORS_TOKEN"

    with_env(url => "https://env.example/errors", token => "env-token") { assert Atelier::ErrorReport.configured? }
    with_env(url => nil, token => "env-token") { assert_not Atelier::ErrorReport.configured? }
    with_env(url => "https://env.example/errors", token => "") { assert_not Atelier::ErrorReport.configured? }
  end

  private

  def in_environment(name)
    before = Rails.env
    Rails.env = name
    yield
  ensure
    Rails.env = before
  end

  def with_credentials(peronix)
    credentials = Rails.application.credentials
    credentials.define_singleton_method(:peronix) { peronix }
    yield
  ensure
    credentials.singleton_class.remove_method(:peronix)
  end
end
