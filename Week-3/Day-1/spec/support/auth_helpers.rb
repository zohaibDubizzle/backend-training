module AuthHelpers
  def auth_headers(user)
    { "Authorization" => "Bearer #{user.generate_token_for(:api)}" }
  end
end

RSpec.configure do |config|
  config.include AuthHelpers, type: :request
end
