# Day 5 - Ruby tooling and testing

I turned my Day 4 code into a small project with a Gemfile, a .ruby-version, RuboCop and RSpec.

## Setup

```bash
bundle install
bundle exec rspec
bundle exec rubocop
```

.ruby-version

```
3.4.6
```

Gemfile

```ruby
# frozen_string_literal: true

source "https://rubygems.org"

ruby file: ".ruby-version"

group :development, :test do
  gem "debug"
  gem "rspec", "~> 3.13"
  gem "rubocop", require: false
end
```

.rubocop.yml

```yaml
AllCops:
  NewCops: enable
  TargetRubyVersion: 3.4
  SuggestExtensions: false
  Exclude:
    - "vendor/**/*"

Style/StringLiterals:
  EnforcedStyle: double_quotes

Style/Documentation:
  Enabled: false
```

.rspec

```
--require spec_helper
--format documentation
```

## Code

lib/car.rb

```ruby
# frozen_string_literal: true

require_relative "priceable"
require_relative "not_for_sale"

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
    raise NotForSale, self if sold?

    @sold = true
  end
end
```

lib/priceable.rb

```ruby
# frozen_string_literal: true

module Priceable
  def discounted_price(percent = 10)
    price - (price * percent / 100)
  end
end
```

lib/not_for_sale.rb

```ruby
# frozen_string_literal: true

class NotForSale < StandardError
  def initialize(car)
    super("#{car.make} is already sold")
  end
end
```

lib/garage.rb

```ruby
# frozen_string_literal: true

class Garage
  include Enumerable

  def initialize(cars)
    @cars = cars
  end

  def each(&)
    @cars.each(&)
  end
end
```

lib/car_stats.rb

```ruby
# frozen_string_literal: true

module CarStats
  def self.average_price_per_make(cars)
    cars.group_by { |car| car["make"] }.transform_values do |list|
      list.sum { |car| car["price"] } / list.size
    end
  end

  def self.makes_with_more_than(cars, limit)
    counts = cars.each_with_object(Hash.new(0)) { |car, total| total[car["make"]] += 1 }
    counts.select { |_make, count| count > limit }.keys
  end
end
```

## Tests

spec/spec_helper.rb

```ruby
# frozen_string_literal: true

require "debug"
require_relative "../lib/car"
require_relative "../lib/garage"
require_relative "../lib/car_stats"
```

spec/car_spec.rb

```ruby
# frozen_string_literal: true

RSpec.describe Car do
  let(:car) { described_class.new(make: "Toyota", price: 20_000) }

  it "takes 10% off by default" do
    expect(car.discounted_price).to eq(18_000)
  end

  it "takes off the percent you pass" do
    expect(car.discounted_price(25)).to eq(15_000)
  end

  it "gives 15% off a Honda" do
    honda = described_class.new(make: "Honda", price: 18_000)
    expect(honda.discounted_price(15)).to eq(15_300)
  end

  it "is sold after you buy it" do
    car.buy
    expect(car).to be_sold
  end

  it "raises NotForSale when the car is already sold" do
    sold_car = described_class.new(make: "BMW", price: 45_000, sold: true)
    expect { sold_car.buy }.to raise_error(NotForSale, "BMW is already sold")
  end
end
```

spec/garage_spec.rb

```ruby
# frozen_string_literal: true

RSpec.describe Garage do
  let(:toyota) { Car.new(make: "Toyota", price: 20_000) }
  let(:bmw) { Car.new(make: "BMW", price: 45_000, sold: true) }
  let(:garage) { described_class.new([toyota, bmw]) }

  it "yields each car to the block" do
    expect { |block| garage.each(&block) }.to yield_successive_args(toyota, bmw)
  end

  it "works with Enumerable methods" do
    expect(garage.reject(&:sold?).map(&:make)).to eq(["Toyota"])
  end
end
```

spec/car_stats_spec.rb

```ruby
# frozen_string_literal: true

RSpec.describe CarStats do
  let(:cars) do
    [
      { "make" => "Toyota", "price" => 10_000 },
      { "make" => "Toyota", "price" => 20_000 },
      { "make" => "Honda", "price" => 30_000 }
    ]
  end

  it "works out the average price per make" do
    expect(described_class.average_price_per_make(cars)).to eq("Toyota" => 15_000, "Honda" => 30_000)
  end

  it "finds makes with more than a number of cars" do
    expect(described_class.makes_with_more_than(cars, 1)).to eq(["Toyota"])
  end
end
```

Result:

```
Car
  takes 10% off by default
  takes off the percent you pass
  gives 15% off a Honda
  is sold after you buy it
  raises NotForSale when the car is already sold

CarStats
  works out the average price per make
  finds makes with more than a number of cars

Garage
  yields each car to the block
  works with Enumerable methods

9 examples, 0 failures
```

## RuboCop

First run gave 47 offenses. Most were about single vs double quotes, so I set it to double quotes. I also turned off the rule that wants a comment on every class. After that:

```
10 files inspected, no offenses detected
```

## Debugging a failing test

I wrote a test I thought was right and put binding.break in it:

```ruby
it "gives 15% off" do
  car = described_class.new(make: "Honda", price: 18_000)
  binding.break
  expect(car.discounted_price(15)).to eq(15_500)
end
```

When I ran it, it stopped at binding.break and I could look at the car:

```
(rdbg) p car
=> #<Car @make="Honda", @price=18000, @sold=false>
(rdbg) p car.discounted_price(15)
=> 15300
(rdbg) continue

expected: 15500
     got: 15300
```

The code was fine, my test was wrong. 15% of 18,000 is 2,700, so the price should be 15,300. I fixed the test and took out binding.break. RuboCop also warns if you forget it (Lint/Debugger).
