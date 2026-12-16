require "rails_helper"

RSpec.describe AcceptOffer do
  self.use_transactional_tests = false

  after do
    Offer.delete_all
    Car.delete_all
    Dealer.delete_all
  end

  let(:dealer) { Dealer.create!(name: "Race Motors", city: "Karachi", phone: "021-0000000") }
  let(:car) { dealer.cars.create!(make: "Toyota", model: "Corolla", year: 2020, price_cents: 1_500_000) }

  def race(offer_ids)
    allow_any_instance_of(Car).to receive(:status).and_wrap_original { |original| original.call.tap { sleep 0.05 } }
    gate = Queue.new

    threads = offer_ids.map do |id|
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          gate.pop
          AcceptOffer.call(Offer.find(id)).status
        end
      end
    end

    offer_ids.size.times { gate << :go }
    threads.map(&:value)
  end

  it "accepts only one of two offers on the same car when they race" do
    ids = 2.times.map { |i| car.offers.create!(buyer_name: "Buyer #{i}", amount_cents: 1_400_000).id }

    results = race(ids)

    expect(results).to contain_exactly(:accepted, :conflict)
    expect(car.offers.where(status: "accepted").count).to eq(1)
    expect(car.reload.status).to eq("sold")
  end

  it "accepts the same offer only once when two requests race" do
    id = car.offers.create!(buyer_name: "Ali", amount_cents: 1_400_000).id

    results = race([id, id])

    expect(results).to contain_exactly(:accepted, :conflict)
  end

  it "stops a second accepted offer at the database even without the lock" do
    first = car.offers.create!(buyer_name: "Ali", amount_cents: 1_400_000)
    second = car.offers.create!(buyer_name: "Sara", amount_cents: 1_450_000)
    first.update_columns(status: "accepted")

    expect { second.update_columns(status: "accepted") }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "rejects the other open offers when one is accepted" do
    winner = car.offers.create!(buyer_name: "Ali", amount_cents: 1_400_000)
    loser = car.offers.create!(buyer_name: "Sara", amount_cents: 1_300_000)

    expect(described_class.call(winner).status).to eq(:accepted)
    expect(loser.reload.status).to eq("rejected")
    expect(described_class.call(loser).status).to eq(:conflict)
  end
end
