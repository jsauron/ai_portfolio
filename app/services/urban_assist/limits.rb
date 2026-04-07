# frozen_string_literal: true

module UrbanAssist
  module Limits
    DISPLAY_MESSAGES = Integer(ENV.fetch("URBAN_ASSIST_DISPLAY_MESSAGES", "150"))
    CONTEXT_MESSAGES = Integer(ENV.fetch("URBAN_ASSIST_CONTEXT_MESSAGES", "32"))
    LLM_TIMEOUT_SEC = Integer(ENV.fetch("URBAN_ASSIST_LLM_TIMEOUT_SEC", "120"))
  end
end
