require "rails"
require "active_record/railtie"
require "active_job/railtie"
require "action_controller/railtie"
require "action_mailer/railtie"
require "atelier-rails"

# The smallest app Atelier runs: Rails' own sign-in, and Solid Errors.
class Dummy < Rails::Application
  config.root = File.expand_path("..", __dir__)
  config.load_defaults 8.1
  config.eager_load = true
  config.secret_key_base = "dummy"
  config.logger = Logger.new(nil)
  config.cache_store = :memory_store
  config.active_record.maintain_test_schema = false
  config.active_job.queue_adapter = :test
  config.action_mailer.delivery_method = :test
  config.action_mailer.default_url_options = { host: "example.com" }
  config.action_dispatch.show_exceptions = :rescuable
  config.i18n.available_locales = %i[en es]
end
