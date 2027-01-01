module UserHelpers
  def create_user(name = "user", **attributes)
    User.create!(username: name, email: "#{name}@example.com", password: "password123", **attributes)
  end
end

RSpec.configure { |config| config.include UserHelpers }
