ENV["BUNDLE_GEMFILE"] ||= File.expand_path("../Gemfile", __dir__)

require "bundler/setup" # Set up gems listed in the Gemfile.
require "bootsnap/setup" # Speed up boot time by caching expensive operations.

# Charge config/.env avant les initializers (clés API pour RubyLLM, etc.)
rails_env = ENV.fetch("RAILS_ENV", "development")
if rails_env == "development" || rails_env == "test"
  begin
    require "dotenv"
    root = File.expand_path("..", __dir__)
    [ File.join(root, ".env"), File.join(root, "config", ".env") ].each do |path|
      Dotenv.load(path) if File.exist?(path)
    end
  rescue LoadError
  end
end
