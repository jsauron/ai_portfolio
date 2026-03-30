# frozen_string_literal: true

Hashid::Rails.configure do |config|
  config.salt = ENV.fetch("HASHID_SALT") { Rails.application.secret_key_base }
  config.min_hash_length = 8
  config.sign_hashids = true
end
