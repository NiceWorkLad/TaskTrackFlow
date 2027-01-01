require "spec_helper"
ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
abort("The Rails environment is running in production mode!") if Rails.env.production?
require "rspec/rails"
require "turbo/broadcastable/test_helper"

Rails.root.glob("spec/support/**/*.rb").sort.each { |file| require file }

begin
  ActiveRecord::Migration.maintain_test_schema!
rescue ActiveRecord::PendingMigrationError => e
  abort e.to_s.strip
end

RSpec.configure do |config|
  config.use_transactional_fixtures = true
  config.infer_spec_type_from_file_location!
  config.filter_rails_from_backtrace!

  # Lets request specs call sign_in(user) instead of posting the login form.
  config.include Devise::Test::IntegrationHelpers, type: :request
  config.include Devise::Test::IntegrationHelpers, type: :system
  config.include ActiveSupport::Testing::TimeHelpers

  # Jobs (welcome email, PIN email) are queued, not run, during specs.
  config.before { ActiveJob::Base.queue_adapter = :test }

  config.before(type: :system) do
    driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 1400 ] do |options|
      # Use Chromium where Chrome itself isn't installed.
      chromium = "/usr/bin/chromium"
      options.binary = chromium if !system("which google-chrome > /dev/null 2>&1") && File.exist?(chromium)
    end
  end
end
