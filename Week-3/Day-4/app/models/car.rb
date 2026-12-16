class Car < ApplicationRecord
  STATUSES = %w[available sold].freeze
  STALE_AFTER = 30.days

  belongs_to :dealer
  has_many :inspections, dependent: :destroy
  has_many :price_alerts, dependent: :delete_all
  has_many :price_drops, dependent: :delete_all
  has_many :offers, dependent: :delete_all

  scope :available, -> { where(status: "available") }
  scope :cheaper_than, ->(price_cents) { where("price_cents <= ?", price_cents) }
  scope :search, ->(term) {
    pattern = "%#{sanitize_sql_like(term)}%"
    where("cars.make ILIKE :pattern OR cars.model ILIKE :pattern", pattern: pattern)
  }
  scope :going_stale, -> { available.where(stale_at: nil).where(updated_at: ...STALE_AFTER.ago) }

  validates :make, :model, presence: true
  validates :year, numericality: { only_integer: true, greater_than_or_equal_to: 1900, less_than_or_equal_to: 2100 }
  validates :price_cents, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :status, inclusion: { in: STATUSES }

  before_update :clear_stale, if: :stale_at?
  after_update :record_price_drop, if: :price_dropped?
  after_update_commit :enqueue_price_drop_email

  def stale?
    stale_at.present?
  end

  private

  def clear_stale
    self.stale_at = nil if (changed - %w[stale_at updated_at]).any?
  end

  def price_dropped?
    saved_change_to_price_cents? && price_cents < price_cents_before_last_save
  end

  def record_price_drop
    @price_drop = price_drops.create!(old_price_cents: price_cents_before_last_save, new_price_cents: price_cents)
  end

  def enqueue_price_drop_email
    return unless @price_drop

    PriceDropEmailJob.perform_later(@price_drop.id)
    @price_drop = nil
  end
end
