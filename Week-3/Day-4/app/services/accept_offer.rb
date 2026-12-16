class AcceptOffer
  Result = Struct.new(:status, :offer)

  def self.call(offer)
    new(offer).call
  end

  def initialize(offer)
    @offer = offer
  end

  def call
    car = @offer.car
    accepted = false

    car.with_lock do
      @offer.reload

      if @offer.status == "open" && car.status == "available"
        @offer.update!(status: "accepted")
        car.update!(status: "sold")
        car.offers.where(status: "open").update_all(status: "rejected", updated_at: Time.current)
        accepted = true
      end
    end

    Result.new(accepted ? :accepted : :conflict, @offer)
  rescue ActiveRecord::RecordNotUnique
    Result.new(:conflict, @offer.reload)
  end
end
