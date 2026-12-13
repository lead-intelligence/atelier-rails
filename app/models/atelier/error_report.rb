require "net/http"

module Atelier
  class ErrorReport
    Refused = Class.new(StandardError)

    class << self
      def configured?
        url.present? && token.present?
      end

      def deliver(entry)
        uri = URI(url)
        request = Net::HTTP::Post.new(uri, "Authorization" => "Bearer #{token}", "Content-Type" => "application/json")
        request.body = entry.to_json

        response = Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https") { |http| http.request(request) }
        raise Refused, "Atelier answered #{response.code}" unless response.is_a?(Net::HTTPSuccess)
      end

      private

      def url
        credentials[:errors_url] || ENV["PERONIX_ERRORS_URL"]
      end

      def token
        credentials[:errors_token] || ENV["PERONIX_ERRORS_TOKEN"]
      end

      # Credentials load in every environment: read elsewhere, a test or a
      # developer's computer would report its errors too.
      def credentials
        Rails.env.production? ? Rails.application.credentials.peronix.to_h : {}
      end
    end
  end
end
