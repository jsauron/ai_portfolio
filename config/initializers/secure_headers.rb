# frozen_string_literal: true

GOOGLE_FONTS_ORIGINS = %w[https://fonts.googleapis.com https://fonts.gstatic.com].freeze

SecureHeaders::Configuration.default do |config|
  config.x_frame_options = "DENY"
  config.x_content_type_options = "nosniff"
  config.x_xss_protection = "0"
  config.referrer_policy = %w[strict-origin-when-cross-origin]

  config.hsts = if Rails.env.production?
    "max-age=#{1.year.to_i}; includeSubDomains"
  else
    SecureHeaders::OPT_OUT
  end

  if Rails.env.production?
    config.csp = {
      default_src: %w['self'],
      script_src: %w['self' 'nonce' 'strict-dynamic'],
      style_src: %w['self' 'unsafe-inline'] + GOOGLE_FONTS_ORIGINS,
      font_src: %w['self' data:] + GOOGLE_FONTS_ORIGINS,
      img_src: %w['self' data:],
      connect_src: %w['self'],
      object_src: %w['none'],
      frame_ancestors: %w['none'],
      base_uri: %w['self'],
      form_action: %w['self']
    }
  else
    config.csp = {
      default_src: %w['self'],
      script_src: %w['self' 'unsafe-inline' 'unsafe-eval'],
      style_src: %w['self' 'unsafe-inline'] + GOOGLE_FONTS_ORIGINS,
      font_src: %w['self' data:] + GOOGLE_FONTS_ORIGINS,
      img_src: %w['self' data:],
      connect_src: %w['self'],
      object_src: %w['none'],
      base_uri: %w['self'],
      form_action: %w['self']
    }
  end
end

# Bridge: importmap-rails reads `request.content_security_policy_nonce` to add
# nonces to its own inline <script> tags. This generator feeds it the SAME nonce
# that secure_headers will embed in the CSP header (lazy-generated, idempotent).
Rails.application.config.content_security_policy_nonce_generator = ->(request) {
  SecureHeaders.content_security_policy_script_nonce(request)
}
Rails.application.config.content_security_policy_nonce_directives = %w[script-src]
