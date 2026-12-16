require "rails_helper"
require "fugit"

RSpec.describe MarkStaleListingsJob, type: :job do
  let(:dealer) { Dealer.create!(name: "Test Motors", city: "Karachi", phone: "021-0000000") }

  def car_updated(days_ago, status: "available")
    car = dealer.cars.create!(make: "Toyota", model: "Corolla", year: 2020, price_cents: 1_000_000, status: status)
    car.update_columns(updated_at: days_ago.days.ago)
    car
  end

  it "is enqueued on the default queue" do
    expect { described_class.perform_later }.to have_enqueued_job(described_class).on_queue("default")
  end

  it "is scheduled every night in recurring.yml" do
    config = YAML.load_file(Rails.root.join("config/recurring.yml"))
    entry = config.dig("production", "mark_stale_listings")

    expect(entry["class"].constantize).to eq(described_class)
    expect(Fugit.parse(entry["schedule"]).to_cron_s).to eq("0 2 * * *")
  end

  it "marks only available cars not updated for 30 days" do
    old = car_updated(31)
    fresh = car_updated(5)
    sold = car_updated(60, status: "sold")

    expect(described_class.perform_now).to eq(1)

    expect(old.reload).to be_stale
    expect(fresh.reload).not_to be_stale
    expect(sold.reload).not_to be_stale
  end

  it "is safe to run twice" do
    old = car_updated(31)
    described_class.perform_now
    first_stale_at = old.reload.stale_at

    travel 1.day do
      expect(described_class.perform_now).to eq(0)
    end
    expect(old.reload.stale_at).to eq(first_stale_at)
  end

  it "keeps updated_at, which stays the last real edit" do
    old = car_updated(31)

    expect { described_class.perform_now }.not_to change { old.reload.updated_at }
  end
end
