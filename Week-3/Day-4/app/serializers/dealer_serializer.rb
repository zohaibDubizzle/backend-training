class DealerSerializer
  def initialize(dealer, cars_count:)
    @dealer = dealer
    @cars_count = cars_count
  end

  def as_json(*)
    {
      id: @dealer.id,
      name: @dealer.name,
      city: @dealer.city,
      cars_count: @cars_count,
      users: @dealer.users.map(&:email)
    }
  end
end
