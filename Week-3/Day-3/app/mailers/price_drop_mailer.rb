class PriceDropMailer < ApplicationMailer
  default from: "alerts@cars.test"

  def price_dropped(price_drop:, email:)
    @price_drop = price_drop
    @car = price_drop.car
    mail to: email, subject: "Price drop: #{@car.year} #{@car.make} #{@car.model}"
  end
end
