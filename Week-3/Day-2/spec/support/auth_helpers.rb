module AuthHelpers
  def auth_headers(user)
    { "Authorization" => "Bearer #{user.generate_token_for(:api)}" }
  end

  def count_queries(&block)
    count = 0
    counter = ->(*, payload) { count += 1 unless payload[:name].in?(%w[SCHEMA TRANSACTION]) || payload[:cached] }
    ActiveSupport::Notifications.subscribed(counter, "sql.active_record", &block)
    count
  end
end

RSpec.configure do |config|
  config.include AuthHelpers, type: :request
end
