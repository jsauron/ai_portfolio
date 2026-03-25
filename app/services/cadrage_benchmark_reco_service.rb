# frozen_string_literal: true

# Recommandation textuelle (Claude) pour le benchmark de cadrage B2B — prompt aligné sur l’UI.
class CadrageBenchmarkRecoService
  def self.call(context)
    new(context).call
  end

  def initialize(context)
    @ctx = context.is_a?(Hash) ? context.with_indifferent_access : {}.with_indifferent_access
  end

  def call
    scores = Array(@ctx[:scores])
    raise ArgumentError, "scores requis" if scores.blank?

    top = scores.first
    name = top.is_a?(Hash) ? top[:name].to_s : top.to_s
    raise ArgumentError, "solution gagnante invalide" if name.blank?

    prompt = build_prompt(name, scores)

    text = fetch_anthropic(prompt)
    {
      title: "#{name} — Recommandation pour votre profil",
      text: text
    }
  end

  private

  def anthropic_key
    ENV["ANTHROPIC_API_KEY"].presence
  end

  def build_prompt(top_name, scores)
    c = @ctx
    besoins = Array(c[:besoins]).join(", ").presence || "non précisés"
    s0 = scores[0].is_a?(Hash) ? scores[0] : {}
    s1 = scores[1].is_a?(Hash) ? scores[1] : {}
    s2 = scores[2].is_a?(Hash) ? scores[2] : {}

    <<~PROMPT.strip
      Tu es un expert e-commerce B2B. Tu rédiges une synthèse pour le sponsor projet, en tenant compte que la solution prioritaire retenue par le scoring est #{top_name}.

      Contexte client :
      - Secteur : #{c[:secteur]}, CA #{c[:ca]}, #{c[:pctDigital]}% du CA en ligne
      - ERP : #{c[:erp]}, CRM : #{c[:crm]}, plateforme actuelle : #{c[:currentPlatform]}
      - Budget : #{c[:budget]}, #{c[:nbComptes]} comptes B2B
      - Besoins fonctionnels prioritaires : #{besoins}
      - PIM envisagé : #{c[:pim]}

      Résultats du scoring IA :
      1. #{s0[:name]} — #{s0[:totalScore]}/100
      2. #{s1[:name]} — #{s1[:totalScore]}/100
      3. #{s2[:name]} — #{s2[:totalScore]}/100

      Rédige en 3-4 phrases maximum une recommandation stratégique percutante pour le COPIL sponsor (DSI + Dir. E-commerce).
      Justifie pourquoi #{top_name} est la meilleure solution pour ce profil précis.
      Mentionne un point de vigilance concret. Sois direct, expert, sans jargon inutile. Réponds en français.
    PROMPT
  end

  def fetch_anthropic(prompt)
    raise "ANTHROPIC_API_KEY manquante" unless anthropic_key

    require "net/http"
    require "json"
    require "uri"

    uri = URI("https://api.anthropic.com/v1/messages")
    body = {
      model: ENV.fetch("ANTHROPIC_MODEL", "claude-sonnet-4-20250514"),
      max_tokens: 1000,
      messages: [
        { role: "user", content: prompt }
      ]
    }

    req = Net::HTTP::Post.new(uri)
    req["x-api-key"] = anthropic_key
    req["anthropic-version"] = "2023-06-01"
    req["content-type"] = "application/json"
    req.body = body.to_json

    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    http.open_timeout = 15
    http.read_timeout = 60
    res = http.request(req)
    raise "Anthropic HTTP #{res.code}" unless res.is_a?(Net::HTTPSuccess)

    json = JSON.parse(res.body)
    text = json.dig("content", 0, "text").to_s
    raise "réponse vide" if text.blank?

    text
  end
end
