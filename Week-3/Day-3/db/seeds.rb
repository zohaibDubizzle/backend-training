srand(42)

PriceDrop.delete_all
PriceAlert.delete_all
Inspection.delete_all
User.delete_all
Car.delete_all
Dealer.delete_all

named = [
  { name: "Zohaib Motors", city: "Karachi", phone: "021-1111111" },
  { name: "Ahsan Autos", city: "Lahore", phone: "042-2222222" },
  { name: "Kamran Cars", city: "Islamabad", phone: "051-3333333" },
  { name: "Sadique Wheels", city: "Karachi", phone: "021-4444444" },
  { name: "Ali Lot", city: "Multan", phone: "061-5555555" }
]

cities = %w[Karachi Lahore Islamabad Multan Peshawar Quetta Faisalabad]
more = (6..100).map { |i| { name: "Dealer #{i}", city: cities.sample, phone: format("0300-%07d", i) } }

Dealer.insert_all!(named + more)
dealers = Dealer.order(:id).to_a
with_cars = dealers.reject { |dealer| dealer.name == "Ali Lot" }

models = {
  "Toyota" => %w[Corolla Yaris Camry],
  "Honda" => %w[Civic City Accord],
  "Suzuki" => %w[Alto Swift Cultus],
  "Kia" => %w[Sportage Picanto],
  "Hyundai" => %w[Tucson Elantra]
}

cars = 10_000.times.map do |i|
  make = models.keys.sample

  {
    dealer_id: with_cars.sample.id,
    make: make,
    model: models[make].sample,
    year: rand(2010..2024),
    price_cents: rand(5_000..60_000) * 100,
    status: i % 5 == 0 ? "sold" : "available",
    updated_at: rand(0..90).days.ago
  }
end
cars.each_slice(1_000) { |batch| Car.insert_all!(batch) }

car_ids = Car.pluck(:id)
inspections = 5_000.times.map do
  { car_id: car_ids.sample, result: %w[pass fail].sample, score: rand(40..100), inspected_at: rand(1..365).days.ago }
end
inspections.each_slice(1_000) { |batch| Inspection.insert_all!(batch) }

alerts = car_ids.first(20).flat_map do |car_id|
  [{ car_id: car_id, email: "buyer1@buyers.test" }, { car_id: car_id, email: "buyer2@buyers.test" }]
end
PriceAlert.insert_all!(alerts)

digest = BCrypt::Password.create("password123")
User.insert_all!(dealers.each_with_index.map { |dealer, i| { dealer_id: dealer.id, email: "dealer#{i + 1}@cars.test", password_digest: digest } })

ActiveRecord::Base.connection.execute("ANALYZE")

puts "#{Dealer.count} dealers, #{Car.count} cars, #{Inspection.count} inspections, #{PriceAlert.count} price alerts, #{User.count} users"
puts "Login: dealer1@cars.test to dealer100@cars.test, password: password123"
