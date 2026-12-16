require "rails_helper"

RSpec.describe Car, type: :model do
  let(:dealer) { Dealer.create!(name: "Test Motors", city: "Karachi", phone: "021-0000000") }
  let!(:car) { dealer.cars.create!(make: "Toyota", model: "Corolla", year: 2020, price_cents: 2_000_000) }

  describe "price drop" do
    it "records the drop and enqueues the email job when the price falls" do
      expect { car.update!(price_cents: 1_800_000) }
        .to change(PriceDrop, :count).by(1)
        .and have_enqueued_job(PriceDropEmailJob).on_queue("mailers")

      drop = PriceDrop.last
      expect(drop).to have_attributes(car_id: car.id, old_price_cents: 2_000_000, new_price_cents: 1_800_000, notified_at: nil)
      expect(PriceDropEmailJob).to have_been_enqueued.with(drop.id)
    end

    it "does not enqueue when the price goes up" do
      expect { car.update!(price_cents: 2_500_000) }.not_to have_enqueued_job(PriceDropEmailJob)
    end

    it "does not enqueue when something else changes" do
      expect { car.update!(model: "Yaris") }.not_to have_enqueued_job(PriceDropEmailJob)
    end

    it "does not enqueue when a new car is created" do
      expect { dealer.cars.create!(make: "Kia", model: "Picanto", year: 2022, price_cents: 1) }
        .not_to have_enqueued_job(PriceDropEmailJob)
    end
  end

  describe "stale listings" do
    before { car.update_columns(stale_at: 1.day.ago) }

    it "is no longer stale once the dealer edits it" do
      car.update!(price_cents: 1_900_000)

      expect(car.reload).not_to be_stale
    end

    it "stays stale when nothing changes" do
      car.save!

      expect(car.reload).to be_stale
    end
  end
end
