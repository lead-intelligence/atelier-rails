class User < ApplicationRecord
  include Atelier::Account

  has_secure_password
  has_many :sessions
  normalizes :email_address, with: ->(email) { email.strip.downcase }
  validates :name, presence: true

  scope :able_to_sign_in, -> { where.not(confirmed_at: nil) }
end
