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
      # not blank: its name, and a role it is given (`atelier_roles`). The app's
      # own validations check the values.
      def give_atelier_access!(email:, name: nil, role: nil)
        user = find_or_initialize_by(email_address: email)
        user.password = SecureRandom.base58(24) if user.new_record?
        user.confirmed_at ||= Time.current
        user.name = name if name.present?
        user.atelier_role = role if role.present?
        user.save!
        user
      end

      # The roles Atelier can give a person, key => label: each person the app
      # names in `atelier.people` that its users can be.
      def atelier_roles
        I18n.t("atelier.people").to_h { |key, label| [ key.to_s, label ] }.select { |key, _| atelier_role?(key) }
      end

      # A role is a yes-or-no column of that name, or a value of `role`.
      def atelier_role?(key)
        columns_hash[key]&.type == :boolean || column_names.include?("role")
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

    # Gives the role, which `atelier_role?` accepts; it takes none away.
    def atelier_role=(key)
      raise ArgumentError, "this app has no role #{key}" unless self.class.atelier_role?(key)

      self.class.columns_hash[key]&.type == :boolean ? self[key] = true : self.role = key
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
