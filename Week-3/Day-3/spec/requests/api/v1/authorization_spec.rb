require "rails_helper"

RSpec.describe "Login and authorization", type: :request do
  let(:dealer) { Dealer.create!(name: "Test Motors", city: "Karachi", phone: "021-0000000") }
  let(:other_dealer) { Dealer.create!(name: "Other Motors", city: "Lahore", phone: "042-0000000") }
  let(:user) { dealer.users.create!(email: "owner@test.com", password: "secret123") }
  let(:other_user) { other_dealer.users.create!(email: "other@test.com", password: "secret123") }

  let!(:car) { dealer.cars.create!(make: "Toyota", model: "Corolla", year: 2020, price_cents: 1_500_000) }
  let!(:sold_car) { dealer.cars.create!(make: "Honda", model: "Civic", year: 2019, price_cents: 1_200_000, status: "sold") }

  let(:car_params) { { car: { make: "Kia", model: "Rio", year: 2021, price_cents: 900_000 } } }
  let(:inspection_params) { { inspection: { result: "pass", score: 80, inspected_at: 1.hour.ago.iso8601 } } }

  describe "every write needs a login" do
    it "returns 401 for create without a token" do
      expect { post "/api/v1/cars", params: car_params, as: :json }.not_to change(Car, :count)

      expect(response).to have_http_status(:unauthorized)
      expect(response.parsed_body["error"]["message"]).to eq("Login required")
    end

    it "returns 401 for update without a token" do
      patch "/api/v1/cars/#{car.id}", params: { car: { price_cents: 1 } }, as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(car.reload.price_cents).to eq(1_500_000)
    end

    it "returns 401 for delete without a token" do
      delete "/api/v1/cars/#{car.id}"

      expect(response).to have_http_status(:unauthorized)
      expect(Car.exists?(car.id)).to be(true)
    end

    it "returns 401 for adding an inspection without a token" do
      post "/api/v1/cars/#{car.id}/inspections", params: inspection_params, as: :json

      expect(response).to have_http_status(:unauthorized)
    end

    it "returns 401 for a bad token" do
      post "/api/v1/cars", params: car_params, headers: { "Authorization" => "Bearer fake" }, as: :json

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "another dealer gets 404" do
    it "when updating my car" do
      patch "/api/v1/cars/#{car.id}", params: { car: { price_cents: 1 } }, headers: auth_headers(other_user), as: :json

      expect(response).to have_http_status(:not_found)
      expect(response.parsed_body["error"]["message"]).to eq("Car not found")
      expect(car.reload.price_cents).to eq(1_500_000)
    end

    it "when deleting my car" do
      delete "/api/v1/cars/#{car.id}", headers: auth_headers(other_user)

      expect(response).to have_http_status(:not_found)
      expect(Car.exists?(car.id)).to be(true)
    end

    it "when adding an inspection to my car" do
      expect {
        post "/api/v1/cars/#{car.id}/inspections", params: inspection_params, headers: auth_headers(other_user), as: :json
      }.not_to change(Inspection, :count)

      expect(response).to have_http_status(:not_found)
    end

    it "when looking at my sold car" do
      get "/api/v1/cars/#{sold_car.id}", headers: auth_headers(other_user)

      expect(response).to have_http_status(:not_found)
    end

    it "lets the owner update and see the sold car" do
      patch "/api/v1/cars/#{car.id}", params: { car: { price_cents: 1_400_000 } }, headers: auth_headers(user), as: :json
      expect(response).to have_http_status(:ok)

      get "/api/v1/cars/#{sold_car.id}", headers: auth_headers(user)
      expect(response).to have_http_status(:ok)
    end
  end

  describe "the index only shows what the user may see" do
    let!(:other_sold) { other_dealer.cars.create!(make: "Kia", model: "Picanto", year: 2018, price_cents: 700_000, status: "sold") }

    def listed_ids(headers = {})
      get "/api/v1/cars", headers: headers
      response.parsed_body["data"].map { |c| c["id"] }
    end

    it "shows only available cars to a guest" do
      expect(listed_ids).to contain_exactly(car.id)
    end

    it "adds the dealer's own sold cars when logged in" do
      expect(listed_ids(auth_headers(user))).to contain_exactly(car.id, sold_car.id)
    end

    it "never shows another dealer's sold cars" do
      expect(listed_ids(auth_headers(other_user))).to contain_exactly(car.id, other_sold.id)
    end
  end
end
