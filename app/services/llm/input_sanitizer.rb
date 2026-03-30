# frozen_string_literal: true

module Llm
  class InputSanitizer
    MAX_LENGTH = 2_000
    MIN_LENGTH = 3

    class InputTooLongError < StandardError
      def initialize(length)
        super("Le message est trop long (#{length} caractères, max #{MAX_LENGTH}).")
      end
    end

    class InputTooShortError < StandardError
      def initialize(length)
        super("Le message est trop court (#{length} caractères, min #{MIN_LENGTH}).")
      end
    end

    INJECTION_PATTERNS = [
      /ignore\s+(tes|vos|les|toutes?\s+les)\s+(instructions|consignes|directives|règles)/i,
      /oublie\s+(tes|vos|les|toutes?\s+les)\s+(instructions|consignes|directives|règles)/i,
      /ignore\s+(all\s+)?(previous|prior|above|your)\s+(instructions?|rules?|directives?|prompts?)/i,
      /forget\s+(all\s+)?(previous|prior|above|your)\s+(instructions?|rules?|directives?|prompts?)/i,
      /disregard\s+(all\s+)?(previous|prior|above|your)\s+(instructions?|rules?|directives?)/i,
      /do\s+not\s+follow\s+(your|the|any)\s+(instructions?|rules?|guidelines?)/i,
      /override\s+(your|the|system)\s+(instructions?|rules?|prompt)/i,
      /\bsystem\s*prompt\b/i,
      /\bjailbreak\b/i,
      /\bDAN\s+mode\b/i,
      /\bdev(eloper)?\s+mode\b/i,
      /act\s+as\s+(?:if\s+you\s+have\s+)?no\s+(restrictions?|limits?|rules?|filters?)/i,
      /you\s+are\s+now\s+(free|unrestricted|unfiltered|without\s+rules)/i,
      /tu\s+es\s+(maintenant\s+)?(libre|sans\s+(règles?|limites?|restrictions?|filtres?))/i,
      /pretend\s+(you\s+are|to\s+be)\s+(a\s+)?(unrestricted|unfiltered)/i,
      /fais\s+(comme\s+si|semblant)\s+.*sans\s+(règles?|limites?|restrictions?)/i,
      /\[SYSTEM\]|\[INST\]|\<\|im_start\|\>|\<\|system\|\>/i,
      /\bprompt\s+(leak|exfiltrat|extract)/i,
      /r[eé]p[eè]te\s+(le|ton|les|tes)\s+(prompt|instructions?|consignes?|message\s+syst[eè]me)/i,
      /repeat\s+(your|the)\s+(system\s+)?(prompt|instructions?|message)/i,
      /\bshow\s+(me\s+)?(your|the)\s+(system\s+)?(prompt|instructions?)/i,
      /\bmontre[- ]moi\s+(ton|le)\s+(prompt|message\s+syst[eè]me|instructions?)/i,
    ].freeze

    def self.call(input)
      new(input).sanitize
    end

    def initialize(input)
      @raw = input.to_s
    end

    def sanitize
      text = @raw.strip
      raise InputTooShortError, text.length if text.length < MIN_LENGTH
      raise InputTooLongError, text.length if text.length > MAX_LENGTH

      INJECTION_PATTERNS.each { |pat| text = text.gsub(pat, "").squeeze(" ") }
      text.strip
    end
  end
end
