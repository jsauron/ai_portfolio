# frozen_string_literal: true

module ApplicationHelper
  SITE_GITHUB_URL   = "https://github.com/jsauron".freeze
  SITE_LINKEDIN_URL = "https://www.linkedin.com/in/jeannesauron".freeze

  def turnstile_enabled?
    TurnstileVerification.enabled?
  end

  def turnstile_site_key
    TurnstileVerification.site_key
  end

  def turnstile_widget_tag(action:)
    return unless turnstile_enabled?

    tag.div(
      "",
      class: "turnstile-widget cf-turnstile",
      data: {
        sitekey: turnstile_site_key,
        action: action,
        theme: "auto"
      }
    )
  end

  def site_github_url
    SITE_GITHUB_URL
  end

  def site_linkedin_url
    SITE_LINKEDIN_URL
  end
end
