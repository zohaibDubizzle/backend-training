require "rails_helper"

RSpec.describe "GET /api/v1/stats", type: :request do
  let(:dealer) { Dealer.create!(name: "Test Motors", city: "Karachi", phone: "021-0000000") }

  before do
    allow(Rails).to receive(:cache).and_return(ActiveSupport::Cache::MemoryStore.new)

    dealer.cars.create!(make: "Toyota", model: "Corolla", year: 2020, price_cents: 1_000_000)
    dealer.cars.create!(make: "Honda", model: "Civic", year: 2021, price_cents: 2_000_000)
    dealer.cars.create!(make: "Honda", model: "City", year: 2019, price_cents: 3_000_000, status: "sold")
  end

  it "returns the car stats" do
    get "/api/v1/stats"

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to include(
      "total" => 3, "available" => 2, "sold" => 1, "average_price_cents" => 1_500_000,
      "cars_by_make" => { "Honda" => 2, "Toyota" => 1 }
    )
  end

  it "serves the second request from the cache" do
    first = count_queries { get "/api/v1/stats" }
    generated_at = response.parsed_body["generated_at"]

    second = count_queries { get "/api/v1/stats" }

    expect(response.parsed_body["generated_at"]).to eq(generated_at)
    expect(second).to eq(1)
    expect(first).to be > second
  end

  it "builds fresh stats when a car changes" do
    get "/api/v1/stats"
    generated_at = response.parsed_body["generated_at"]

    travel 1.second do
      Car.find_by(model: "Civic").update!(status: "sold")
      get "/api/v1/stats"
    end

    expect(response.parsed_body["generated_at"]).not_to eq(generated_at)
    expect(response.parsed_body["sold"]).to eq(2)
  end

  it "builds fresh stats when a car is added or deleted" do
    get "/api/v1/stats"

    dealer.cars.create!(make: "Kia", model: "Rio", year: 2022, price_cents: 900_000)
    get "/api/v1/stats"
    expect(response.parsed_body["total"]).to eq(4)

    Car.find_by(model: "Rio").destroy!
    get "/api/v1/stats"
    expect(response.parsed_body["total"]).to eq(3)
  end
end
