class CarStats
  def cache_key
    ["car-stats", Car.all.cache_key_with_version]
  end

  def to_h
    by_status = Car.group(:status).count

    {
      total: by_status.values.sum,
      available: by_status.fetch("available", 0),
      sold: by_status.fetch("sold", 0),
      average_price_cents: Car.where(status: "available").average(:price_cents)&.round,
      cars_by_make: Car.group(:make).order(:make).count,
      generated_at: Time.current
    }
  end
end
