# Week 1 checkpoint - Car stats CLI

A small Ruby tool that loads dealers and cars from CSV files into SQLite with the sqlite3 gem, then prints the average price per make and the dealers with no cars.

## Run it

```bash
gem install sqlite3
ruby car_stats.rb dealers.csv cars.csv
```

## car_stats.rb

```ruby
require "csv"
require "sqlite3"

if ARGV.size != 2
  puts "Usage: ruby car_stats.rb DEALERS_CSV CARS_CSV"
  exit 1
end

dealers_file, cars_file = ARGV

[dealers_file, cars_file].each do |file|
  unless File.exist?(file)
    puts "File not found: #{file}"
    exit 1
  end
end

db = SQLite3::Database.new("car_stats.db")
db.execute("PRAGMA foreign_keys = ON")

db.execute_batch(<<~SQL)
  DROP TABLE IF EXISTS cars;
  DROP TABLE IF EXISTS dealers;

  CREATE TABLE dealers (
    id   INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    city TEXT NOT NULL
  );

  CREATE TABLE cars (
    id        INTEGER PRIMARY KEY,
    dealer_id INTEGER NOT NULL REFERENCES dealers (id),
    make      TEXT NOT NULL,
    model     TEXT NOT NULL,
    year      INTEGER NOT NULL,
    price     INTEGER NOT NULL CHECK (price >= 0)
  );
SQL

begin
  db.transaction do
    CSV.foreach(dealers_file, headers: true) do |row|
      db.execute("INSERT INTO dealers (id, name, city) VALUES (?, ?, ?)",
                 [Integer(row["id"]), row["name"], row["city"]])
    end

    CSV.foreach(cars_file, headers: true) do |row|
      db.execute("INSERT INTO cars (id, dealer_id, make, model, year, price) VALUES (?, ?, ?, ?, ?, ?)",
                 [Integer(row["id"]), Integer(row["dealer_id"]), row["make"], row["model"],
                  Integer(row["year"]), Integer(row["price"])])
    end
  end
rescue SQLite3::Exception, ArgumentError, TypeError => e
  puts "Could not load the CSV files: #{e.message}"
  exit 1
end

dealer_count = db.get_first_value("SELECT COUNT(*) FROM dealers")
car_count = db.get_first_value("SELECT COUNT(*) FROM cars")
puts "Loaded #{dealer_count} dealers and #{car_count} cars"
puts

puts "Average price per make:"
db.execute("SELECT make, ROUND(AVG(price)) FROM cars GROUP BY make ORDER BY make").each do |make, average|
  puts "  #{make}: #{average.to_i}"
end
puts

puts "Dealers with no cars:"
no_cars = db.execute(<<~SQL)
  SELECT dealers.name, dealers.city
  FROM dealers
  LEFT JOIN cars ON cars.dealer_id = dealers.id
  WHERE cars.id IS NULL
  ORDER BY dealers.name
SQL

if no_cars.empty?
  puts "  none"
else
  no_cars.each { |name, city| puts "  #{name} (#{city})" }
end
```

## The CSV files

dealers.csv

```
id,name,city
1,Desert Motors,Dubai
2,Gulf Autos,Cairo
3,Palm Cars,Dubai
4,Nile Wheels,Giza
5,City Drive,Lahore
6,Green Auto,Alexandria
```

cars.csv (first few rows, there are 30 cars)

```
id,dealer_id,make,model,year,price
1,4,Kia,Rio,2025,158000
2,2,Toyota,Corolla,2016,271000
3,1,Kia,Sportage,2012,47000
4,5,BMW,320i,2017,120000
5,1,Kia,Rio,2023,105000
...
```

## Output

```
Loaded 6 dealers and 30 cars

Average price per make:
  BMW: 221600
  Honda: 211250
  Kia: 211556
  Nissan: 291800
  Toyota: 208857

Dealers with no cars:
  Green Auto (Alexandria)
  Palm Cars (Dubai)
```

All the inserts happen in one transaction, so if one row is bad nothing gets saved. Average price is a GROUP BY make, and dealers with no cars is a LEFT JOIN where the car is NULL.

If something is wrong it stops with a message:

```
ruby car_stats.rb
Usage: ruby car_stats.rb DEALERS_CSV CARS_CSV

ruby car_stats.rb dealers.csv nope.csv
File not found: nope.csv

car with dealer_id 99
Could not load the CSV files: FOREIGN KEY constraint failed

price "abc"
Could not load the CSV files: invalid value for Integer(): "abc"
```
