module Atelier
  # What Atelier does with the app's User. The app gives it `able_to_sign_in`,
  # the scope of the accounts that can sign in with their password, and may
  # redefine any method here that does not fit its users.
  module Account
    extend ActiveSupport::Concern

    DEMO_DOMAIN = "demo.test"

    included do
      scope :demo, -> { where(arel_table[:email_address].matches("%@#{DEMO_DOMAIN}")) }
      scope :not_demo, -> { where(arel_table[:email_address].does_not_match("%@#{DEMO_DOMAIN}")) }
    end

    class_methods do
      # Nil when the account already exists: it is left as it is.
      def create_atelier_owner!(email:, password:)
        user = find_or_initialize_by(email_address: email)
        return unless user.new_record?

        user.update!(name: "Owner", password:, confirmed_at: Time.current)
        user
      end

      # The account for the email, made when missing, with each value that is
      # not blank. The app's own validations check the values.
      def give_atelier_access!(email:, **values)
        user = find_or_initialize_by(email_address: email)
        user.password = SecureRandom.base58(24) if user.new_record?
        user.confirmed_at ||= Time.current
        values.compact_blank.each do |column, value|
          raise ArgumentError, "this app's users have no #{column}" unless column_names.include?(column.to_s)

          user.public_send(:"#{column}=", value)
        end
        user.save!
        user
      end

      # Someone to try the app as, such as a simulated person: an account
      # like the one at `like`, with its own email, name and password, or a
      # plain account without `like`.
      def create_atelier_person!(email:, name:, password:, like: nil)
        user = like ? find_by!(email_address: like).dup : new
        user.update!(email_address: email, name:, password:, confirmed_at: Time.current)
        user
      end

      def demo_account!(role, name:)
        find_or_create_by!(email_address: "#{role}@#{DEMO_DOMAIN}") do |user|
          user.name = name
          user.password = SecureRandom.base58(24)
          user.confirmed_at = Time.current
        end
      end

      # The owner, the oldest account outside the demo domain, then the demo ones.
      def atelier_people
        people = able_to_sign_in.order(:id)
        [ people.not_demo.first, *people.demo ].compact
      end

      def from_atelier_token(token, key:)
        payload, signature = token.to_s.split(".", 2)
        return unless ActiveSupport::SecurityUtils.secure_compare(OpenSSL::HMAC.hexdigest("SHA256", key, payload.to_s), signature.to_s)
        return unless JSON.parse(Base64.urlsafe_decode64(payload), symbolize_names: true) in { email: String => email, exp: Integer => exp }

        able_to_sign_in.find_by(email_address: email) if exp >= Time.current.to_i
      rescue ArgumentError, JSON::ParserError
        nil
      end
    end

    def atelier_label
      if email_address.end_with?("@#{DEMO_DOMAIN}")
        I18n.t("atelier.people.#{email_address.delete_suffix("@#{DEMO_DOMAIN}")}", default: name)
      else
        I18n.t("atelier.people.owner")
      end
    end
  end
end
