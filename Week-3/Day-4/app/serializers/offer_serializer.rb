class OfferSerializer
  def initialize(offer)
    @offer = offer
  end

  def as_json(*)
    {
      id: @offer.id,
      car_id: @offer.car_id,
      buyer_name: @offer.buyer_name,
      amount_cents: @offer.amount_cents,
      status: @offer.status,
      created_at: @offer.created_at
    }
  end
end
