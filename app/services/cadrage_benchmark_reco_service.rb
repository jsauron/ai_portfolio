# frozen_string_literal: true

# Recommandation textuelle (GitHub Models) pour le benchmark de cadrage B2B — prompt aligné sur l’UI.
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

    text = fetch_github_models(prompt)
    {
      title: "#{name} — Recommandation pour votre profil",
      text: text
    }
  end

  private

  def github_models_configured?
    ENV["GITHUB_TOKEN"].present? || ENV["OPENAI_API_KEY"].present?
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

  def fetch_github_models(prompt)
    raise "GITHUB_TOKEN ou OPENAI_API_KEY manquant" unless github_models_configured?

    text = GithubModelsClient.new.chat(
      messages: [ { role: "user", content: prompt } ],
      max_tokens: 1000,
      temperature: 0.3
    ).to_s
    raise "réponse vide" if text.blank?

    text
  end
end
