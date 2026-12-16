class PriceDropEmailJob < ApplicationJob
  queue_as :mailers

  discard_on ActiveJob::DeserializationError

  def perform(price_drop_id)
    price_drop = PriceDrop.find_by(id: price_drop_id)
    return if price_drop.nil?
    return unless price_drop.claim!

    begin
      price_drop.car.price_alerts.find_each do |alert|
        PriceDropMailer.price_dropped(price_drop: price_drop, email: alert.email).deliver_now
      end
    rescue StandardError
      price_drop.release!
      raise
    end
  end
end
