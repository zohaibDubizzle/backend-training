class Inspection < ApplicationRecord
  RESULTS = %w[pass fail].freeze
  belongs_to :car

  validates :result, inclusion: { in: RESULTS }
  validates :score, numericality: { only_integer: true, in: 0..100 }
  validates :inspected_at, presence: true

end
