class CarSerializer
  def initialize(car)
    @car = car
  end

  def as_json(*)
    {
      id: @car.id,
      make: @car.make,
      model: @car.model,
      year: @car.year,
      price_cents: @car.price_cents,
      status: @car.status,
      stale: @car.stale?,
      lock_version: @car.lock_version,
      dealer: {
        id: @car.dealer.id,
        name: @car.dealer.name,
        city: @car.dealer.city
      }
    }
  end
end
