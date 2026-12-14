require "rails_helper"

RSpec.describe "Api::V1::Cars", type: :request do
  let(:dealer) { Dealer.create!(name: "Test Motors", city: "Karachi", phone: "021-0000000") }

  def create_car(attrs = {})
    dealer.cars.create!({ make: "Toyota", model: "Corolla", year: 2020, price_cents: 1_500_000 }.merge(attrs))
  end

  describe "GET /api/v1/cars" do
    before { 12.times { |i| create_car(model: "Car #{i}") } }

    it "returns the first page with metadata" do
      get "/api/v1/cars"

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["data"].size).to eq(10)
      expect(response.parsed_body["meta"]).to eq(
        "page" => 1, "per_page" => 10, "total" => 12, "total_pages" => 2
      )
    end

    it "returns the second page" do
      get "/api/v1/cars", params: { page: 2 }

      expect(response.parsed_body["data"].size).to eq(2)
      expect(response.parsed_body["meta"]["page"]).to eq(2)
    end

    it "uses per_page" do
      get "/api/v1/cars", params: { per_page: 5 }

      expect(response.parsed_body["data"].size).to eq(5)
      expect(response.parsed_body["meta"]["total_pages"]).to eq(3)
    end

    it "includes the dealer on each car" do
      get "/api/v1/cars"

      expect(response.parsed_body["data"].first["dealer"]).to eq(
        "id" => dealer.id, "name" => "Test Motors", "city" => "Karachi"
      )
    end
  end

  describe "GET /api/v1/cars/:id" do
    it "returns the car with its dealer" do
      car = create_car

      get "/api/v1/cars/#{car.id}"

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body).to include("id" => car.id, "make" => "Toyota", "model" => "Corolla")
      expect(response.parsed_body["dealer"]["name"]).to eq("Test Motors")
    end

    it "returns 404 when the car does not exist" do
      get "/api/v1/cars/0"

      expect(response).to have_http_status(:not_found)
      expect(response.parsed_body["error"]["message"]).to eq("Car not found")
    end
  end

  describe "POST /api/v1/cars" do
    it "creates a car and returns 201" do
      params = { car: { make: "Honda", model: "Civic", year: 2021, price_cents: 1_300_000, dealer_id: dealer.id } }

      expect {
        post "/api/v1/cars", params: params, as: :json
      }.to change(Car, :count).by(1)

      expect(response).to have_http_status(:created)
      expect(response.headers["Location"]).to end_with("/api/v1/cars/#{Car.last.id}")
      expect(response.parsed_body["make"]).to eq("Honda")
      expect(response.parsed_body["dealer"]["id"]).to eq(dealer.id)
    end

    it "returns 422 with the errors when the data is invalid" do
      params = { car: { make: "", year: 1800, price_cents: -5, dealer_id: dealer.id } }

      expect {
        post "/api/v1/cars", params: params, as: :json
      }.not_to change(Car, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body["error"]["status"]).to eq(422)
      expect(response.parsed_body["error"]["details"].keys).to contain_exactly("make", "model", "year", "price_cents")
    end

    it "returns 422 when the dealer does not exist" do
      params = { car: { make: "Kia", model: "Rio", year: 2021, price_cents: 900_000, dealer_id: 0 } }

      post "/api/v1/cars", params: params, as: :json

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body["error"]["details"]["dealer"]).to eq(["must exist"])
    end
  end
end
