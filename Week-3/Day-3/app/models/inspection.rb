class Inspection < ApplicationRecord
  RESULTS = %w[pass fail].freeze

  belongs_to :car

  validates :result, inclusion: { in: RESULTS }
  validates :score, numericality: { only_integer: true, in: 0..100 }
  validates :inspected_at, presence: true
  validate :inspected_at_not_in_future

  private

  def inspected_at_not_in_future
    return if inspected_at.blank? || inspected_at <= Time.current

    errors.add(:inspected_at, "can't be in the future")
  end
end
