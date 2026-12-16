class PriceAlert < ApplicationRecord
  belongs_to :car

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }, uniqueness: { scope: :car_id }
end
