class Offer < ApplicationRecord
  STATUSES = %w[open accepted rejected].freeze

  belongs_to :car

  validates :buyer_name, presence: true
  validates :amount_cents, numericality: { only_integer: true, greater_than: 0 }
  validates :status, inclusion: { in: STATUSES }
  validates :idempotency_key, length: { maximum: 255 }
end
