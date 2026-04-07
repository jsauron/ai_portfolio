# frozen_string_literal: true

module Dvf
  # Extrait le code département pour l’URL geo-dvf (métropole, Corse 2A/2B, DOM 971–976).
  module DepCode
    module_function

    def from_insee(insee_code)
      code = insee_code.to_s.strip
      return if code.blank?

      prefix2 = code[0..1]&.upcase
      dom3 = code[0..2]

      if prefix2 == "2A" || prefix2 == "2B"
        prefix2
      elsif %w[971 972 973 974 976].include?(dom3)
        dom3
      else
        code[0..1]
      end
    end
  end
end
