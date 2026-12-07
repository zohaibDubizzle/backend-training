Car.delete_all
Dealer.delete_all

dealers = [
  { name: "Zohaib Motors", city: "Karachi", phone: "021-1111111" },
  { name: "Ahsan Autos", city: "Lahore", phone: "042-2222222" },
  { name: "Kamran Cars", city: "Islamabad", phone: "051-3333333" },
  { name: "Sadique Wheels", city: "Karachi", phone: "021-4444444" },
  { name: "Ali Lot", city: "Multan", phone: "061-5555555" }
].map { |attrs| Dealer.create!(attrs) }

models = {
  "Toyota" => %w[Corolla Yaris Camry],
  "Honda" => %w[Civic City Accord],
  "Suzuki" => %w[Alto Swift Cultus],
  "Kia" => %w[Sportage Picanto],
  "Hyundai" => %w[Tucson Elantra]
}

50.times do |i|
  make = models.keys.sample

  Car.create!(
    dealer: dealers.first(4).sample,
    make: make,
    model: models[make].sample,
    year: rand(2010..2024),
    price_cents: rand(5_000..60_000) * 100,
    status: i % 5 == 0 ? "sold" : "available"
  )
end

puts "#{Dealer.count} dealers, #{Car.count} cars"