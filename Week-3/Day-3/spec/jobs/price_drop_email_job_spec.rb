require "rails_helper"

RSpec.describe PriceDropEmailJob, type: :job do
  let(:dealer) { Dealer.create!(name: "Test Motors", city: "Karachi", phone: "021-0000000") }
  let(:car) { dealer.cars.create!(make: "Toyota", model: "Corolla", year: 2020, price_cents: 2_000_000) }
  let(:price_drop) { car.price_drops.create!(old_price_cents: 2_000_000, new_price_cents: 1_800_000) }
  let(:deliveries) { ActionMailer::Base.deliveries }

  before do
    car.price_alerts.create!(email: "a@buyers.test")
    car.price_alerts.create!(email: "b@buyers.test")
    deliveries.clear
  end

  it "emails everyone watching the car" do
    expect { described_class.perform_now(price_drop.id) }.to change { deliveries.size }.by(2)

    mail = deliveries.last
    expect(deliveries.map(&:to).flatten).to contain_exactly("a@buyers.test", "b@buyers.test")
    expect(mail.subject).to eq("Price drop: 2020 Toyota Corolla")
    expect(mail.body.encoded).to include("Old price: 20,000", "New price: 18,000", "You save:  2,000")
    expect(price_drop.reload.notified_at).to be_present
  end

  it "is safe to run twice" do
    described_class.perform_now(price_drop.id)

    expect { described_class.perform_now(price_drop.id) }.not_to change { deliveries.size }
  end

  it "lets a retry send again when sending fails" do
    allow(PriceDropMailer).to receive(:price_dropped).and_raise(StandardError, "mail server down")

    expect { described_class.perform_now(price_drop.id) }.to raise_error(StandardError, "mail server down")
    expect(price_drop.reload.notified_at).to be_nil

    allow(PriceDropMailer).to receive(:price_dropped).and_call_original
    expect { described_class.perform_now(price_drop.id) }.to change { deliveries.size }.by(2)
  end

  it "does nothing when the price drop is gone" do
    expect { described_class.perform_now(0) }.not_to change { deliveries.size }
  end

  it "sends the emails end to end when a dealer drops the price" do
    car

    expect { perform_enqueued_jobs { car.update!(price_cents: 1_500_000) } }.to change { deliveries.size }.by(2)
  end
end
