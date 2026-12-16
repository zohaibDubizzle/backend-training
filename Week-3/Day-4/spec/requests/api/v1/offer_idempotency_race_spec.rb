require "rails_helper"

RSpec.describe "Idempotency-Key race on POST /api/v1/cars/:car_id/offers", type: :request do
  self.use_transactional_tests = false

  after do
    Offer.delete_all
    Car.delete_all
    Dealer.delete_all
  end

  let(:dealer) { Dealer.create!(name: "Race Motors", city: "Karachi", phone: "021-0000000") }
  let(:car) { dealer.cars.create!(make: "Toyota", model: "Corolla", year: 2020, price_cents: 1_500_000) }

  it "creates one offer when two requests with the same key arrive together" do
    allow(Offer).to receive(:find_by).and_wrap_original { |original, *args| original.call(*args).tap { sleep 0.05 } }
    body = { offer: { buyer_name: "Ali", amount_cents: 1_400_000 } }.to_json
    gate = Queue.new

    threads = 2.times.map do
      Thread.new do
        session = ActionDispatch::Integration::Session.new(Rails.application)
        gate.pop
        session.post "/api/v1/cars/#{car.id}/offers", params: body,
                     headers: { "CONTENT_TYPE" => "application/json", "Idempotency-Key" => "same-key" }
        [session.response.status, session.response.parsed_body["id"], session.response.headers["Idempotent-Replayed"]]
      end
    end
    2.times { gate << :go }
    results = threads.map(&:value)

    expect(Offer.count).to eq(1)
    expect(results.map(&:first)).to eq([201, 201])
    expect(results.map { |r| r[1] }.uniq).to eq([Offer.last.id])
    expect(results.map(&:last)).to contain_exactly(nil, "true")
  end
end
