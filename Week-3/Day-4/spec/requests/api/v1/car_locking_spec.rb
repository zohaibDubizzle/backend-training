require "rails_helper"

RSpec.describe "Optimistic locking on PATCH /api/v1/cars/:id", type: :request do
  let(:dealer) { Dealer.create!(name: "Test Motors", city: "Karachi", phone: "021-0000000") }
  let(:user) { dealer.users.create!(email: "owner@test.com", password: "secret123") }
  let(:car) { dealer.cars.create!(make: "Toyota", model: "Corolla", year: 2020, price_cents: 1_500_000) }

  def load_version
    get "/api/v1/cars/#{car.id}", headers: auth_headers(user)
    response.parsed_body["lock_version"]
  end

  def edit(price_cents, lock_version)
    patch "/api/v1/cars/#{car.id}", params: { car: { price_cents: price_cents, lock_version: lock_version } },
                                    headers: auth_headers(user), as: :json
  end

  it "returns 409 when someone else saved the car first" do
    version = load_version
    edit(1_400_000, version)
    expect(response).to have_http_status(:ok)

    edit(1_300_000, version)

    expect(response).to have_http_status(:conflict)
    expect(response.parsed_body["error"]["message"]).to eq("Car was changed by someone else, reload and try again")
    expect(response.parsed_body["error"]["details"]["current"]["price_cents"]).to eq(1_400_000)
    expect(car.reload.price_cents).to eq(1_400_000)
  end

  it "saves when the lock_version is current and returns the new one" do
    version = load_version

    edit(1_400_000, version)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["lock_version"]).to eq(version + 1)
  end
end
