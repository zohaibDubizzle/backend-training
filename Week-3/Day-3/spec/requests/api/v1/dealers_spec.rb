require "rails_helper"

RSpec.describe "GET /api/v1/dealers", type: :request do
  def add_dealers(count)
    count.times do |i|
      dealer = Dealer.create!(name: "Dealer #{Dealer.count + 1}", city: "Karachi", phone: "021-000#{i}")
      dealer.users.create!(email: "owner#{dealer.id}@test.com", password: "secret123")
      (i + 1).times { dealer.cars.create!(make: "Toyota", model: "Corolla", year: 2020, price_cents: 1_000_000) }
    end
  end

  it "returns each dealer with its cars count and users" do
    add_dealers(3)

    get "/api/v1/dealers"

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["data"].map { |d| d["cars_count"] }).to eq([1, 2, 3])
    expect(response.parsed_body["data"].first["users"]).to eq(["owner#{Dealer.first.id}@test.com"])
    expect(response.parsed_body["meta"]["total"]).to eq(3)
  end

  it "shows 0 for a dealer with no cars" do
    Dealer.create!(name: "Empty Lot", city: "Multan", phone: "061-0000000")

    get "/api/v1/dealers"

    expect(response.parsed_body["data"].first["cars_count"]).to eq(0)
  end

  it "runs the same number of queries for 2 dealers and 10 dealers" do
    add_dealers(2)
    get "/api/v1/dealers"
    few = count_queries { get "/api/v1/dealers" }

    add_dealers(8)
    many = count_queries { get "/api/v1/dealers" }

    expect(many).to eq(few)
  end
end
