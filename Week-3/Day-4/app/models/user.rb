class User < ApplicationRecord
  belongs_to :dealer

  has_secure_password

  generates_token_for :api, expires_in: 12.hours do
    password_salt.last(10)
  end

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, length: { minimum: 8 }, allow_nil: true
end
