ENV["BUNDLE_GEMFILE"] ||= File.expand_path("../Gemfile", __dir__)

require "bundler/setup" # Set up gems listed in the Gemfile.

# Bootsnap peut provoquer un crash au chargement de `json` (Ruby 3.3.x + certaines versions).
# Contournement : DISABLE_BOOTSNAP=1 bin/rails server
unless ENV["DISABLE_BOOTSNAP"] == "1"
  require "bootsnap/setup" # Speed up boot time by caching expensive operations.
end

# Charge .env à la racine avant les initializers (clés API pour RubyLLM, etc.)
rails_env = ENV.fetch("RAILS_ENV", "development")
if rails_env == "development" || rails_env == "test"
  begin
    require "dotenv"
    root = File.expand_path("..", __dir__)
    Dotenv.load(File.join(root, ".env")) if File.exist?(File.join(root, ".env"))
  rescue LoadError
  end
end
