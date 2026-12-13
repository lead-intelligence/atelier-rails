module Atelier
  class ErrorReportJob < ActiveJob::Base
    retry_on ErrorReport::Refused, Net::OpenTimeout, Net::ReadTimeout, SocketError, Errno::ECONNREFUSED,
      wait: :polynomially_longer, attempts: 10
    discard_on ActiveJob::DeserializationError

    def self.report_later(occurrence)
      perform_later(occurrence) if ErrorReport.configured?
    end

    def perform(occurrence)
      ErrorReport.deliver(ErrorFeed.entry(occurrence))
    end
  end
end
