class Car < ApplicationRecord
  STATUSES = %w[available sold].freeze

  belongs_to :dealer
  has_many :inspections, dependent: :destroy

  scope :available, -> { where(status: "available") }
  scope :cheaper_than, ->(price_cents) { where("price_cents <= ?", price_cents) }
  scope :search, ->(term) {
    pattern = "%#{sanitize_sql_like(term)}%"
    where("cars.make ILIKE :pattern OR cars.model ILIKE :pattern", pattern: pattern)
  }

  validates :make, :model, presence: true
  validates :year, numericality: { only_integer: true, greater_than_or_equal_to: 1900, less_than_or_equal_to: 2100 }
  validates :price_cents, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :status, inclusion: { in: STATUSES }
end