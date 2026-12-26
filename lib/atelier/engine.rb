module Atelier
  class Engine < ::Rails::Engine
    isolate_namespace Atelier

    # Staging, the only place with ATELIER_ENTER_KEY, has no mail server: a
    # delivery would only fail and fill its error feed.
    initializer "atelier.staging_mail", before: "action_mailer.set_configs" do |app|
      app.config.action_mailer.perform_deliveries = false if ENV["ATELIER_ENTER_KEY"].present?
    end

    initializer "atelier.keep_children" do
      ActiveSupport.on_load(:active_record_sqlite3adapter) { ActiveRecord::Migrator.prepend(KeepChildren) }
    end

    initializer "atelier.filter_parameters" do |app|
      app.config.filter_parameters += [ /\Atoken\z/ ]
    end

    initializer "atelier.errors" do
      Rails.error.add_middleware(ErrorRoute)

      ActiveSupport::Notifications.subscribe(/\Aerror_(created|reopened)\.solid_errors\z/) do |event|
        ErrorReportJob.report_later(event.payload[:occurrence])
      end
    end
  end
end
