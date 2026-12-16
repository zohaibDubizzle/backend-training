def count_queries
  count = 0
  counter = ->(*, payload) { count += 1 unless payload[:name].in?(%w[SCHEMA TRANSACTION]) || payload[:cached] }
  ActiveSupport::Notifications.subscribed(counter, "sql.active_record") { yield }
  count
end

def explain(sql)
  ActiveRecord::Base.connection.select_values("EXPLAIN ANALYZE #{sql}").each { |line| puts "  #{line}" }
end

puts "== Data =="
puts "#{Dealer.count} dealers, #{Car.count} cars, #{Inspection.count} inspections, #{User.count} users"

puts
puts "== 1. N+1 in the dealers index (20 dealers) =="

slow = count_queries do
  Dealer.order(:id).limit(20).each do |dealer|
    dealer.cars.count
    dealer.users.map(&:email)
  end
end

fast = count_queries do
  dealers = Dealer.includes(:users).order(:id).limit(20).to_a
  counts = Car.where(dealer_id: dealers.map(&:id)).group(:dealer_id).count
  dealers.each do |dealer|
    counts.fetch(dealer.id, 0)
    dealer.users.map(&:email)
  end
end

puts "before fix: #{slow} queries"
puts "after fix:  #{fast} queries"

puts
puts "== 2. EXPLAIN for make = Toyota and price <= 1,000,000 =="
sql = "SELECT COUNT(*) FROM cars WHERE status = 'available' AND make = 'Toyota' AND price_cents <= 1000000"

ActiveRecord::Base.transaction do
  ActiveRecord::Base.connection.execute("DROP INDEX index_cars_on_make_and_price_cents")
  puts "-- without the index:"
  explain(sql)
  raise ActiveRecord::Rollback
end

puts "-- with the index:"
explain(sql)

puts
puts "== 3. Stats cache key =="
stats = CarStats.new
Rails.cache.delete(stats.cache_key)

key_before = stats.cache_key
first = count_queries { Rails.cache.fetch(stats.cache_key) { stats.[to_h } }
second = count_queries { Rails.cache.fetch(stats.cache_key) { stats.to_h } }
puts "key: #{key_before.inspect}"
puts "1st fetch: #{first} queries (builds the stats)"
puts "2nd fetch: #{second} queries (stats come from the cache, nothing rebuilt)"

ActiveRecord::Base.transaction do
  car = Car.where(status: "available").first
  car.update!(status: "sold", updated_at: 1.second.from_now)

  key_after = stats.cache_key
  third = count_queries { Rails.cache.fetch(stats.cache_key) { stats.to_h } }
  puts "after a car changes, key: #{key_after.inspect}"
  puts "key changed: #{key_before != key_after}, 3rd fetch: #{third} queries (fresh stats)"
  raise ActiveRecord::Rollback
end
