require "rails_helper"

RSpec.describe "POST /api/v1/login", type: :request do
  let(:dealer) { Dealer.create!(name: "Test Motors", city: "Karachi", phone: "021-0000000") }
  let!(:user) { dealer.users.create!(email: "owner@test.com", password: "secret123") }

  it "returns a token for the right password" do
    post "/api/v1/login", params: { email: " Owner@Test.com ", password: "secret123" }, as: :json

    expect(response).to have_http_status(:created)
    expect(response.parsed_body["token"]).to be_present
    expect(response.parsed_body["user"]).to include("email" => "owner@test.com", "dealer_id" => dealer.id)
  end

  it "returns 401 for a wrong password" do
    post "/api/v1/login", params: { email: "owner@test.com", password: "wrong" }, as: :json

    expect(response).to have_http_status(:unauthorized)
    expect(response.parsed_body["error"]["message"]).to eq("Invalid email or password")
  end

  it "stops old tokens working after the password changes" do
    headers = auth_headers(user)
    user.update!(password: "newsecret123")

    post "/api/v1/cars", params: { car: { make: "Kia", model: "Rio", year: 2021, price_cents: 900_000 } }, headers: headers, as: :json

    expect(response).to have_http_status(:unauthorized)
  end
end
