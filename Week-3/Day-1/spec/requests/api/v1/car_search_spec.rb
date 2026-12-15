require "rails_helper"

RSpec.describe "GET /api/v1/cars?q=", type: :request do
  let(:dealer) { Dealer.create!(name: "Test Motors", city: "Karachi", phone: "021-0000000") }

  before do
    dealer.cars.create!(make: "Toyota", model: "Corolla", year: 2020, price_cents: 1_500_000)
    dealer.cars.create!(make: "Honda", model: "Civic", year: 2021, price_cents: 1_300_000)
    dealer.cars.create!(make: "Honda", model: "City", year: 2019, price_cents: 1_100_000, status: "sold")
  end

  def search(term)
    get "/api/v1/cars", params: { q: term }
    response.parsed_body["data"].map { |c| c["model"] }
  end

  it "finds cars by make or model, ignoring case" do
    expect(search("honda")).to eq(["Civic"])
    expect(search("coro")).to eq(["Corolla"])
  end

  it "treats SQL in the search as plain text" do
    expect(search("' OR '1'='1")).to eq([])
    expect(search("') OR status = 'sold' --")).to eq([])
    expect(response).to have_http_status(:ok)
  end

  it "does not let the search run a second statement" do
    search("'; DROP TABLE cars; --")

    expect(response).to have_http_status(:ok)
    expect(Car.count).to eq(3)
  end

  it "treats % and _ as normal characters, not wildcards" do
    expect(search("%")).to eq([])
    expect(search("_")).to eq([])
  end

  it "still hides sold cars when searching" do
    expect(search("City")).to eq([])
  end
end
