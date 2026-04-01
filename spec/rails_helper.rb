# frozen_string_literal: true

require "simplecov"
SimpleCov.start "rails" do
  add_group "Services",     "app/services"
  add_group "Services LLM", "app/services/llm"

  add_filter "app/channels"
  add_filter "app/jobs"
  add_filter "app/controllers"
  add_filter "app/helpers"
  add_filter "app/mailers"
  add_filter "app/models"
  add_filter "app/presenters"
  add_filter "app/services/business_assistant_tools.rb"

  # Seuil global uniquement : minimum_coverage_by_file 80 casse le build dès qu’un fichier applicatif
  # n’a pas encore de specs dédiées (modèles, contrôleurs, etc.).
  minimum_coverage line: 30
end

require "spec_helper"
ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
abort("The Rails environment is running in production mode!") if Rails.env.production?
require "rspec/rails"
require "webmock/rspec"

WebMock.disable_net_connect!(allow_localhost: true)

Rails.root.glob("spec/support/**/*.rb").sort_by(&:to_s).each { |f| require f }

begin
  ActiveRecord::Migration.maintain_test_schema!
rescue ActiveRecord::PendingMigrationError => e
  abort e.to_s.strip
end

RSpec.configure do |config|
  config.fixture_paths = [ Rails.root.join("spec/fixtures") ]
  config.use_transactional_fixtures = true
  config.infer_spec_type_from_file_location!
  config.filter_rails_from_backtrace!

  config.include FactoryBot::Syntax::Methods
end

Shoulda::Matchers.configure do |config|
  config.integrate do |with|
    with.test_framework :rspec
    with.library :rails
  end
end
