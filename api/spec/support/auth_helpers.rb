module AuthHelpers
  def auth_headers(user) = { "Authorization" => "Bearer #{AuthToken.issue(user)}" }
end

RSpec.configure { |config| config.include AuthHelpers }
