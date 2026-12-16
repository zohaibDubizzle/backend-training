require "rails_helper"

RSpec.describe "GET /api/v1/dealers/:dealer_id/cars", type: :request do
  let(:dealer) { Dealer.create!(name: "Test Motors", city: "Karachi", phone: "021-0000000") }

  before do
    dealer.cars.create!(make: "Toyota", model: "Corolla", year: 2020, price_cents: 1_000_000)
    dealer.cars.create!(make: "Toyota", model: "Camry", year: 2022, price_cents: 3_000_000)
    dealer.cars.create!(make: "Honda", model: "Civic", year: 2021, price_cents: 1_500_000)
    dealer.cars.create!(make: "Toyota", model: "Yaris", year: 2019, price_cents: 900_000, status: "sold")
  end

  it "filters the dealer's available cars by make and maximum price" do
    get "/api/v1/dealers/#{dealer.id}/cars", params: { make: "Toyota", max_price: 2_000_000 }

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.map { |car| car["model"] }).to eq(["Corolla"])
  end

  it "returns 404 for an unknown dealer" do
    get "/api/v1/dealers/0/cars"

    expect(response).to have_http_status(:not_found)
  end
end
