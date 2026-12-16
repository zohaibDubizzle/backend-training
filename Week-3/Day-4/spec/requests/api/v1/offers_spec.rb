require "rails_helper"

RSpec.describe "Offers", type: :request do
  let(:dealer) { Dealer.create!(name: "Test Motors", city: "Karachi", phone: "021-0000000") }
  let(:user) { dealer.users.create!(email: "owner@test.com", password: "secret123") }
  let(:other_dealer) { Dealer.create!(name: "Other Motors", city: "Lahore", phone: "042-0000000") }
  let(:other_user) { other_dealer.users.create!(email: "other@test.com", password: "secret123") }
  let(:car) { dealer.cars.create!(make: "Toyota", model: "Corolla", year: 2020, price_cents: 1_500_000) }
  let(:offer_params) { { offer: { buyer_name: "Ali", amount_cents: 1_400_000 } } }

  def create_offer(params = offer_params, key: nil)
    headers = key ? { "Idempotency-Key" => key } : {}
    post "/api/v1/cars/#{car.id}/offers", params: params, headers: headers, as: :json
  end

  describe "POST /api/v1/cars/:car_id/offers" do
    it "creates an open offer" do
      expect { create_offer }.to change(Offer, :count).by(1)

      expect(response).to have_http_status(:created)
      expect(response.parsed_body).to include("buyer_name" => "Ali", "amount_cents" => 1_400_000, "status" => "open")
    end

    it "returns 422 for an invalid offer" do
      create_offer({ offer: { buyer_name: "", amount_cents: 0 } })

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body["error"]["details"].keys).to contain_exactly("buyer_name", "amount_cents")
    end

    it "returns 404 for a sold car" do
      car.update!(status: "sold")

      create_offer

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "Idempotency-Key" do
    it "creates the offer only once when the same request is sent twice" do
      create_offer(key: "key-123")
      first = response.parsed_body

      expect { create_offer(key: "key-123") }.not_to change(Offer, :count)

      expect(response).to have_http_status(:created)
      expect(response.parsed_body).to eq(first)
      expect(response.headers["Idempotent-Replayed"]).to eq("true")
    end

    it "creates two offers for two different keys" do
      expect {
        create_offer(key: "key-1")
        create_offer(key: "key-2")
      }.to change(Offer, :count).by(2)
    end

    it "rejects the same key sent with different data" do
      create_offer(key: "key-123")

      expect { create_offer({ offer: { buyer_name: "Ali", amount_cents: 999 } }, key: "key-123") }.not_to change(Offer, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body["error"]["message"]).to eq("Idempotency-Key was already used with different data")
    end

    it "still creates offers when no key is sent" do
      expect { 2.times { create_offer } }.to change(Offer, :count).by(2)
    end
  end

  describe "POST /api/v1/offers/:id/accept" do
    let(:offer) { car.offers.create!(buyer_name: "Ali", amount_cents: 1_400_000) }

    it "lets the car's dealer accept it and marks the car sold" do
      post "/api/v1/offers/#{offer.id}/accept", headers: auth_headers(user)

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["status"]).to eq("accepted")
      expect(car.reload.status).to eq("sold")
    end

    it "returns 409 when the offer was already accepted" do
      post "/api/v1/offers/#{offer.id}/accept", headers: auth_headers(user)
      post "/api/v1/offers/#{offer.id}/accept", headers: auth_headers(user)

      expect(response).to have_http_status(:conflict)
      expect(response.parsed_body["error"]["details"]["offer_status"]).to eq("accepted")
    end

    it "returns 401 without a token" do
      post "/api/v1/offers/#{offer.id}/accept"

      expect(response).to have_http_status(:unauthorized)
    end

    it "returns 404 for another dealer" do
      post "/api/v1/offers/#{offer.id}/accept", headers: auth_headers(other_user)

      expect(response).to have_http_status(:not_found)
      expect(offer.reload.status).to eq("open")
    end
  end
end
