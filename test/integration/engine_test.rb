require "test_helper"
require "open3"

class EngineTest < ActionDispatch::IntegrationTest
  test "the app keeps every path the engine does not answer" do
    get "/"
    assert_redirected_to new_session_url

    get "/atelier"
    assert_response :not_found
  end

  test "staging, which alone has ATELIER_ENTER_KEY, sends no email, and production does" do
    assert_equal "false", delivers("ATELIER_ENTER_KEY" => "a-key")
    assert_equal "true", delivers("ATELIER_ENTER_KEY" => nil)
  end

  test "the staging key turns the emails off whatever the app says" do
    app = Struct.new(:config).new(ActiveSupport::InheritableOptions.new(action_mailer: ActiveSupport::OrderedOptions.new))
    app.config.action_mailer.perform_deliveries = true

    with_atelier_enter_key { Atelier::Engine.initializers.find { |step| step.name == "atelier.staging_mail" }.run(app) }

    assert_equal false, app.config.action_mailer.perform_deliveries
  end

  test "both languages have the same texts" do
    texts = %w[en es].map { |locale| YAML.load_file(Atelier::Engine.root.join("config/locales/#{locale}.yml"))[locale] }

    assert_equal(*texts.map { |keys| flat(keys) })
  end

  private

  def delivers(env)
    script = 'require "./test/dummy/config/application"; Rails.application.initialize!; print ActionMailer::Base.perform_deliveries'
    output, status = Open3.capture2e({ "RAILS_ENV" => "test" }.merge(env), RbConfig.ruby, "-Ilib", "-e", script,
      chdir: Atelier::Engine.root.to_s)
    assert status.success?, output
    output.lines.last
  end

  def flat(keys, path = [])
    keys.flat_map { |key, value| value.is_a?(Hash) ? flat(value, [ *path, key ]) : [ [ *path, key ].join(".") ] }
  end
end
