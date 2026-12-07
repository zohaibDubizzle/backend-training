class Car < ApplicationRecord
  STATUSES = %w[available sold].freeze

  belongs_to :dealer

  validates :make, :model, presence: true
  validates :year, numericality: { only_integer: true, greater_than_or_equal_to: 1900, less_than_or_equal_to: 2100 }
  validates :price_cents, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :status, inclusion: { in: STATUSES }
end