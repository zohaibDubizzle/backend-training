# Day 4 - Ruby

## cars.json stats

```ruby
require "json"

cars = JSON.parse(File.read("cars.json"))

puts "Average price per make:"
cars.group_by { |car| car["make"] }.each do |make, list|
  average = list.sum { |car| car["price"] } / list.size
  puts "#{make}: #{average}"
end

puts
puts "Makes with more than 10 cars:"
counts = cars.each_with_object(Hash.new(0)) { |car, total| total[car["make"]] += 1 }
counts.select { |make, count| count > 10 }.each do |make, count|
  puts "#{make}: #{count}"
end
```

```
Average price per make:
Toyota: 33411
Nissan: 36428
Honda: 31581
Kia: 36784
BMW: 26725

Makes with more than 10 cars:
Toyota: 15
Honda: 12
```

## Car, Priceable, Garage, NotForSale

```ruby
class NotForSale < StandardError
  def initialize(car)
    super("#{car.make} is already sold")
  end
end

module Priceable
  def discounted_price(percent = 10)
    price - (price * percent / 100)
  end
end

class Car
  include Priceable

  attr_reader :make, :price

  def initialize(make:, price:, sold: false)
    @make = make
    @price = price
    @sold = sold
  end

  def sold?
    @sold
  end

  def buy
    raise NotForSale.new(self) if sold?
    @sold = true
    puts "You bought the #{make} for #{price}"
  end
end

class Garage
  include Enumerable

  def initialize(cars)
    @cars = cars
  end

  def each
    @cars.each { |car| yield car }
  end
end

garage = Garage.new([
  Car.new(make: "Toyota", price: 20_000),
  Car.new(make: "BMW", price: 45_000, sold: true),
  Car.new(make: "Honda", price: 18_000)
])

garage.each do |car|
  puts "#{car.make}: #{car.price}, with discount #{car.discounted_price}"
end

puts "Not sold: #{garage.reject(&:sold?).map(&:make).join(', ')}"

garage.each do |car|
  begin
    car.buy
  rescue NotForSale => e
    puts "Sorry, #{e.message}"
  end
end
```

```
Toyota: 20000, with discount 18000
BMW: 45000, with discount 40500
Honda: 18000, with discount 16200
Not sold: Toyota, Honda
You bought the Toyota for 20000
Sorry, BMW is already sold
You bought the Honda for 18000
```
