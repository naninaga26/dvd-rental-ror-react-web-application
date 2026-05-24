require "spec_helper"

ENV["RAILS_ENV"] ||= "test"

require_relative "../config/environment"

abort("The Rails environment is running in production mode!") if Rails.env.production?

require "rspec/rails"
require "factory_bot_rails"
require "database_cleaner/active_record"
require "shoulda/matchers"
require "webmock/rspec"
require "vcr"

begin
  ActiveRecord::Migration.maintain_test_schema!
rescue ActiveRecord::PendingMigrationError => e
  abort e.to_s.strip
end

# Load all supporting files (factory_bot, database_cleaner, shoulda_matchers, webmock).
Dir[Rails.root.join("spec/support/**/*.rb")].each { require it }

RSpec.configure do |config|
  config.fixture_paths = [ Rails.root.join("spec/fixtures") ] if config.respond_to?(:fixture_paths=)
  config.use_transactional_fixtures = false
  config.infer_spec_type_from_file_location!
  config.filter_rails_from_backtrace!
end
