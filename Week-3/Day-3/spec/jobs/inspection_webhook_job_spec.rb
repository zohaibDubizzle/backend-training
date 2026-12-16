require "rails_helper"

RSpec.describe InspectionWebhookJob, type: :job do
  let(:dealer) { Dealer.create!(name: "Test Motors", city: "Karachi", phone: "021-0000000") }
  let(:car) { dealer.cars.create!(make: "Toyota", model: "Corolla", year: 2020, price_cents: 2_000_000) }
  let(:payload) { { event_id: "evt_1", car_id: car.id, result: "pass", score: 90, inspected_at: "2026-12-01T10:00:00Z" } }

  it "creates the inspection" do
    expect { described_class.perform_now(payload.to_json) }.to change(car.inspections, :count).by(1)

    expect(car.inspections.last).to have_attributes(external_id: "evt_1", result: "pass", score: 90)
  end

  it "is safe to run twice for the same event" do
    described_class.perform_now(payload.to_json)

    expect { described_class.perform_now(payload.to_json) }.not_to change(Inspection, :count)
  end

  it "skips an unknown car" do
    expect { described_class.perform_now(payload.merge(car_id: 0).to_json) }.not_to change(Inspection, :count)
  end

  it "drops an invalid payload instead of retrying it" do
    expect { described_class.perform_now(payload.merge(score: 500).to_json) }.not_to change(Inspection, :count)
    expect { described_class.perform_now("not json") }.not_to raise_error
  end
end
