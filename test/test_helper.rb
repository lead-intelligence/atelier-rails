require "simplecov"
SimpleCov.start do
  enable_coverage :branch
  skip "/test/"
  skip "version.rb"
  minimum_coverage line: 100, branch: 100
end

ENV["RAILS_ENV"] = "test"
require_relative "dummy/config/application"
Rails.application.initialize!
ActiveRecord::Schema.verbose = false
load File.expand_path("dummy/db/schema.rb", __dir__)

require "rails/test_help"
require "webmock/minitest"
require "atelier/test_helper"

class ActiveSupport::TestCase
  include ActiveJob::TestHelper
  include Atelier::TestHelper

  setup { Rails.cache.clear }

  private

  def with_env(values)
    before = values.keys.index_with { |key| ENV[key] }
    values.each { |key, value| ENV[key] = value }
    yield
  ensure
    before.each { |key, value| ENV[key] = value }
  end

  def create_user(email: "ada@example.com", **attributes)
    User.create!(name: "Ada", email_address: email, password: "a-long-password", confirmed_at: Time.current, **attributes)
  end

  def create_error(message: "boom", severity: "error", source: nil)
    SolidErrors::Error.create!(exception_class: "NoMethodError", message:, severity:, source:, fingerprint: SecureRandom.hex(32))
  end

  def record_occurrence(error = create_error, backtrace: "#{Rails.root}/app/models/user.rb:1:in 'User#name'", context: {}, created_at: Time.current)
    error.occurrences.create!(backtrace:, context:, created_at:)
  end

  def with_metrics(metrics, zone: Time.zone_default, labels: {}, &)
    labels = metrics.to_h { |metric| [ metric.key, metric.key.to_s.humanize ] }.merge(labels)
    I18n.backend.store_translations(I18n.locale, business_metrics: labels)
    swap(:weekly, metrics) { swap(:time_zone, zone, &) }
  ensure
    I18n.backend.reload!
  end

  def swap(name, value)
    BusinessMetrics.define_singleton_method(name) { value }
    yield
  ensure
    BusinessMetrics.singleton_class.remove_method(name)
  end

  def bearer(token)
    { "Authorization" => "Bearer #{token}" }
  end
end
