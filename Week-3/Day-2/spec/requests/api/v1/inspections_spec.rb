require "rails_helper"

RSpec.describe "Api::V1::Inspections", type: :request do
  let(:dealer) { Dealer.create!(name: "Test Motors", city: "Karachi", phone: "021-0000000") }
  let(:user) { dealer.users.create!(email: "owner@test.com", password: "secret123") }
  let(:car) { dealer.cars.create!(make: "Toyota", model: "Corolla", year: 2020, price_cents: 1_500_000) }
  let(:other_car) { dealer.cars.create!(make: "Honda", model: "Civic", year: 2021, price_cents: 1_300_000) }

  def create_inspection(target = car, attrs = {})
    target.inspections.create!({ result: "pass", score: 80, inspected_at: 1.day.ago }.merge(attrs))
  end

  describe "GET /api/v1/cars/:car_id/inspections" do
    it "returns only this car's inspections, newest first" do
      old = create_inspection(car, inspected_at: 3.days.ago)
      recent = create_inspection(car, inspected_at: 1.hour.ago)
      create_inspection(other_car)

      get "/api/v1/cars/#{car.id}/inspections"

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["data"].map { |i| i["id"] }).to eq([recent.id, old.id])
      expect(response.parsed_body["meta"]["total"]).to eq(2)
    end

    it "paginates with page and per_page" do
      12.times { |i| create_inspection(car, inspected_at: (i + 1).hours.ago) }

      get "/api/v1/cars/#{car.id}/inspections", params: { page: 2, per_page: 5 }

      expect(response.parsed_body["data"].size).to eq(5)
      expect(response.parsed_body["meta"]).to eq("page" => 2, "per_page" => 5, "total" => 12, "total_pages" => 3)
    end

    it "returns the serialized fields" do
      inspection = create_inspection(car, result: "fail", score: 42)

      get "/api/v1/cars/#{car.id}/inspections"

      expect(response.parsed_body["data"].first.keys).to contain_exactly("id", "car_id", "result", "score", "inspected_at")
      expect(response.parsed_body["data"].first).to include("id" => inspection.id, "car_id" => car.id, "result" => "fail", "score" => 42)
    end

    it "returns 404 when the car does not exist" do
      get "/api/v1/cars/0/inspections"

      expect(response).to have_http_status(:not_found)
      expect(response.parsed_body["error"]["message"]).to eq("Car not found")
    end
  end

  describe "GET /api/v1/cars/:car_id/inspections/:id" do
    it "returns the inspection" do
      inspection = create_inspection

      get "/api/v1/cars/#{car.id}/inspections/#{inspection.id}"

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["id"]).to eq(inspection.id)
    end

    it "returns 404 when the inspection belongs to another car" do
      inspection = create_inspection(other_car)

      get "/api/v1/cars/#{car.id}/inspections/#{inspection.id}"

      expect(response).to have_http_status(:not_found)
      expect(response.parsed_body["error"]["message"]).to eq("Inspection not found")
    end
  end

  describe "POST /api/v1/cars/:car_id/inspections" do
    it "creates an inspection for the car and returns 201" do
      params = { inspection: { result: "pass", score: 91, inspected_at: 2.hours.ago.iso8601 } }

      expect {
        post "/api/v1/cars/#{car.id}/inspections", params: params, headers: auth_headers(user), as: :json
      }.to change(car.inspections, :count).by(1)

      expect(response).to have_http_status(:created)
      expect(response.parsed_body).to include("car_id" => car.id, "result" => "pass", "score" => 91)
      expect(response.headers["Location"]).to end_with("/api/v1/cars/#{car.id}/inspections/#{Inspection.last.id}")
    end

    it "ignores a car_id in the body and uses the one in the URL" do
      params = { inspection: { result: "pass", score: 70, inspected_at: 1.hour.ago.iso8601, car_id: other_car.id } }

      post "/api/v1/cars/#{car.id}/inspections", params: params, headers: auth_headers(user), as: :json

      expect(response.parsed_body["car_id"]).to eq(car.id)
    end

    it "returns 422 with the errors when the data is invalid" do
      params = { inspection: { result: "maybe", score: 150, inspected_at: 1.day.from_now.iso8601 } }

      expect {
        post "/api/v1/cars/#{car.id}/inspections", params: params, headers: auth_headers(user), as: :json
      }.not_to change(Inspection, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body["error"]["details"]).to eq(
        "result" => ["is not included in the list"],
        "score" => ["must be in 0..100"],
        "inspected_at" => ["can't be in the future"]
      )
    end

    it "returns 422 when inspected_at is missing" do
      post "/api/v1/cars/#{car.id}/inspections", params: { inspection: { result: "pass", score: 80 } }, headers: auth_headers(user), as: :json

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body["error"]["details"]["inspected_at"]).to eq(["can't be blank"])
    end

    it "returns 404 when the car does not exist" do
      post "/api/v1/cars/0/inspections", params: { inspection: { result: "pass", score: 80, inspected_at: 1.hour.ago.iso8601 } }, headers: auth_headers(user), as: :json

      expect(response).to have_http_status(:not_found)
    end
  end
end
