# frozen_string_literal: true

class CommunesTool < RubyLLM::Tool
  # Tri déterministe : évite ORDER BY RANDOM() (coûteux à grande échelle).
  SAMPLE_ORDER = Arel.sql("transactions_last_year DESC NULLS LAST, id ASC").freeze

  # Mapping nom de département → code
  DEPARTMENT_MAPPING = {
    "ain" => "01", "aisne" => "02", "allier" => "03", "alpes-de-haute-provence" => "04",
    "hautes-alpes" => "05", "alpes-maritimes" => "06", "ardeche" => "07", "ardennes" => "08",
    "ariege" => "09", "aube" => "10", "aude" => "11", "aveyron" => "12",
    "bouches-du-rhone" => "13", "calvados" => "14", "cantal" => "15", "charente" => "16",
    "charente-maritime" => "17", "cher" => "18", "correze" => "19", "corse-du-sud" => "2A",
    "haute-corse" => "2B", "cote-d-or" => "21", "cotes-d-armor" => "22", "creuse" => "23",
    "dordogne" => "24", "doubs" => "25", "drome" => "26", "eure" => "27",
    "eure-et-loir" => "28", "finistere" => "29", "gard" => "30", "haute-garonne" => "31",
    "gers" => "32", "gironde" => "33", "herault" => "34", "ille-et-vilaine" => "35",
    "indre" => "36", "indre-et-loire" => "37", "isere" => "38", "jura" => "39",
    "landes" => "40", "loir-et-cher" => "41", "loire" => "42", "haute-loire" => "43",
    "loire-atlantique" => "44", "loiret" => "45", "lot" => "46", "lot-et-garonne" => "47",
    "lozere" => "48", "maine-et-loire" => "49", "manche" => "50", "marne" => "51",
    "haute-marne" => "52", "mayenne" => "53", "meurthe-et-moselle" => "54", "meuse" => "55",
    "morbihan" => "56", "moselle" => "57", "nievre" => "58", "nord" => "59",
    "oise" => "60", "orne" => "61", "pas-de-calais" => "62", "puy-de-dome" => "63",
    "pyrenees-atlantiques" => "64", "hautes-pyrenees" => "65", "pyrenees-orientales" => "66",
    "bas-rhin" => "67", "haut-rhin" => "68", "rhone" => "69", "haute-saone" => "70",
    "saone-et-loire" => "71", "sarthe" => "72", "savoie" => "73", "haute-savoie" => "74",
    "paris" => "75", "seine-maritime" => "76", "seine-et-marne" => "77", "yvelines" => "78",
    "deux-sevres" => "79", "somme" => "80", "tarn" => "81", "tarn-et-garonne" => "82",
    "var" => "83", "vaucluse" => "84", "vendee" => "85", "vienne" => "86",
    "haute-vienne" => "87", "vosges" => "88", "yonne" => "89", "territoire-de-belfort" => "90",
    "essonne" => "91", "hauts-de-seine" => "92", "seine-saint-denis" => "93",
    "val-de-marne" => "94", "val-d-oise" => "95", "guadeloupe" => "971",
    "martinique" => "972", "guyane" => "973", "la-reunion" => "974", "mayotte" => "976"
  }.freeze

  description <<~DESC
    Récupère des données immobilières enrichies depuis la table communes.

    IMPORTANT - FORMAT DES PRIX :
    - avg_price_sqm et median_price_sqm sont en EUROS par m² (entiers dans le JSON)
    - Tu dois RECOPIER ces nombres EXACTEMENT depuis la réponse (interdiction de les arrondir,
      « lisser » ou les retrouver de mémoire : pas de « environ 3327 » si le JSON dit 3356).
    - Afficher SANS virgule de séparation des milliers
    - Exemple : 3580 €/m² (PAS 3,580 €/m²)
    - price_evolution_1y et price_evolution_3y sont en pourcentage

    BUDGET D'ACHAT — paramètre budget_euros (optionnel) :
    - Si l'utilisateur donne un budget total, passe-le en budget_euros (entier, ex. 150000).
    - Chaque commune renvoyée peut alors inclure surface_indicative_m2_pour_budget : surface en m²
      calculée par le serveur = budget_euros ÷ median_price_sqm (valeur base, pas une approximation LLM).
    - Cite ce champ tel quel quand il est présent. C'est un ordre de grandeur statistique (médiane DVF),
      pas une annonce immobilière disponible ni une « surface précise » sur le marché réel.

    CHAMPS DISPONIBLES DANS LA BASE :

    Données immobilières :
    - avg_price_sqm : Prix moyen au m² (en €) - POUR ACHAT
    - median_price_sqm : Prix médian au m² retenu pour les calculs (en €) — peut être ajusté si la médiane brute est incohérente
    - median_price_sqm_raw : Médiane brute en base (si median_price_adjusted est true, ne pas la citer à l'utilisateur)
    - median_price_adjusted : true si le serveur a remplacé une médiane suspecte par la moyenne
    - median_price_source : "median" ou "avg_fallback"
    - total_transactions : Nombre total de transactions immobilières
    - transactions_last_year : Nombre de transactions sur la dernière année
    - price_evolution_1y : Évolution des prix sur 1 an (en %)
    - price_evolution_3y : Évolution des prix sur 3 ans (en %)
    - avg_rent_sqm : Loyer moyen au m² (en €/ mois) - POUR LOCATION
    - rent_quality : Indice de qualité du loyer (0-1)
    - nb_obs_commune : Nombre d'observations pour la commune

    Données démographiques et géographiques :
    - population : Population totale de la commune
    - superficie_km2 : Superficie en km²
    - densite : Densité de population (hab/km²)
    - altitude_moyenne : Altitude moyenne (en mètres)
    - altitude_minimale : Altitude minimale (en mètres)
    - altitude_maximale : Altitude maximale (en mètres)
    - latitude_mairie : Latitude de la mairie
    - longitude_mairie : Longitude de la mairie
    - niveau_equipements_services : Niveau d'équipements (1-4)
    - url_wikipedia : Lien Wikipedia
    - url_villedereve : Lien villedereve.fr

    Données administratives :
    - insee_code : Code INSEE (usage interne / cartes ; ne pas l'écrire dans le texte utilisateur)
    - name : Nom de la commune
    - department : Code du département (2 chiffres)
    - region : Nom de la région
    - Aucun identifiant interne n'est renvoyé : ne jamais inventer de « ID » numérique pour une commune.

    SÉLECTION DES COMMUNES :
    Pour département, région ou national : retourne au plus 5 communes après filtres.

    PLAFOND DE PRIX (achat) — paramètre max_median_price_sqm :
    - Quand l'utilisateur donne un budget total ET une surface visée (m²), calcule :
      plafond = budget_total ÷ surface_visée (€/m², arrondi à l'entier inférieur).
    - Passe ce plafond dans max_median_price_sqm pour ne garder que les communes où
      median_price_sqm <= plafond (marché potentiellement compatible avec le couple budget/surface).
    - Sans ce plafond sur une zone large (région, national), les résultats peuvent être des
      marchés très actifs mais chers : ne les présente pas comme « villes où ce budget suffit »
      si tu n'as pas appliqué le filtre.
    - Recherche d'une commune par nom exact : ne pas passer max_median_price_sqm pour exclure
      la commune ; tu expliqueras dans ta réponse si le budget est tendu par rapport au médian.

    Tri ensuite (sort_by ou défaut) : transactions, évolution, etc.

    CHAMP meta (chaque réponse) :
    - meta.communes_de_ce_resultat : liste EXACTE des noms (name) présents dans data.
    - Tu ne dois JAMAIS citer d'autres communes comme « résultat de cette recherche » que celles de cette liste
      pour l'appel correspondant. Pas d'exemples nationaux, pas de grandes villes « en plus ».
    - meta rappelle aussi zone_type, zone_name, max_median_price_sqm et budget_euros lorsqu'ils ont été utilisés :
      aligne ton texte sur ces critères (ex. si max_median_price_sqm est renseigné, dis que ce sont des communes
      dont le médian au m² est sous ce plafond).
  DESC

  param :zone_type, desc: "commune, departement, region ou national"
  param :zone_name, desc: "Nom de la zone (optionnel)", required: false
  param :sort_by, desc: "Critère de tri : price_asc, price_desc, transactions, evolution (optionnel)", required: false
  param :min_population, desc: "Population minimum (optionnel)", required: false
  param :max_median_price_sqm,
    desc: "Plafond €/m² (médian). Budget d'achat ÷ surface cible. Filtre multi-communes (département, région, national).",
    required: false
  param :budget_euros,
    desc: "Budget total d'achat en euros (entier). Ajoute surface_indicative_m2_pour_budget par commune.",
    required: false

  # IMPORTANT : Il faut l'extension postgresql "unaccent"

  def execute(zone_type:, zone_name: nil, sort_by: nil, min_population: nil, max_median_price_sqm: nil,
              budget_euros: nil)
    min_pop = parse_min_population(min_population)
    max_median = parse_max_median_price_sqm(max_median_price_sqm)
    budget = parse_budget_euros(budget_euros)

    rows = case zone_type
    when "commune"
             commune_rows(zone_name, min_pop)
    when "department", "departement"
             multi_zone_rows(resolve_department(zone_name), min_pop, sort_by, max_median)
    when "region"
             multi_zone_rows(resolve_region(zone_name), min_pop, sort_by, max_median)
    when "national"
             base = if max_median
                      Commune.all
             else
                      # Sans plafond prix : échantillon à forte activité (évite de trier toute la table).
                      Commune.order(SAMPLE_ORDER).limit(100)
             end
             multi_zone_rows(base, min_pop, sort_by, max_median)
    else
             return { error: "zone_type invalide" }
    end

    if rows.empty?
      Rails.logger.info("📊 Aucune donnée pour #{zone_type} / #{zone_name}")
      return tool_response_payload([], zone_type: zone_type, zone_name: zone_name, max_median: max_median,
                                   budget: budget)
    end

    data = rows.map { |c| commune_payload(c, budget_euros: budget) }
    Rails.logger.info("📊 Résultat: #{data.count} commune(s) trouvée(s)")
    tool_response_payload(data, zone_type: zone_type, zone_name: zone_name, max_median: max_median, budget: budget)
  end

  private

  def tool_response_payload(data, zone_type:, zone_name:, max_median:, budget:)
    names = data.filter_map { |h| h[:name].presence }
    {
      "meta" => {
        "zone_type" => zone_type,
        "zone_name" => zone_name,
        "max_median_price_sqm" => max_median,
        "budget_euros" => budget,
        "communes_de_ce_resultat" => names,
        "nombre_communes" => names.size
      },
      "data" => data
    }
  end

  def commune_rows(zone_name, min_pop)
    return [] if zone_name.blank?

    z = zone_name.to_s.strip
    c = Commune.where("unaccent(lower(name)) = unaccent(lower(?))", z).first
    c ||= begin
      pattern = "%#{sanitize_like(z)}%"
      Commune
        .where("unaccent(lower(name)) LIKE unaccent(lower(?))", pattern)
        .order(Arel.sql("LENGTH(name) ASC, name ASC"))
        .first
    end
    return [] if c.nil?

    filtered_single(c, min_pop)
  end

  def multi_zone_rows(relation, min_pop, sort_by, max_median)
    return [] if relation.nil? || relation.none?

    rel = relation
    rel = apply_median_cap(rel, max_median)
    return [] if rel.none?

    rel = rel.where("population >= ?", min_pop) if min_pop
    return [] if rel.none?

    rel = apply_smart_sorting(rel, sort_by).limit(5)
    rel.to_a
  end

  def filtered_single(commune, min_pop)
    if min_pop && commune.population.present? && commune.population < min_pop
      []
    else
      [ commune ]
    end
  end

  def resolve_department(zone_name)
    return Commune.none if zone_name.blank?

    normalized = normalize_name(zone_name)
    exact = Commune.where("unaccent(lower(department)) = unaccent(lower(?))", normalized)
    if exact.exists?
      exact
    else
      pattern = "%#{sanitize_like(normalized.to_s)}%"
      Commune.where(
        "unaccent(lower(department)) LIKE unaccent(lower(?))",
        pattern
      )
    end
  end

  def resolve_region(zone_name)
    return Commune.none if zone_name.blank?

    z = zone_name.to_s.strip
    exact = Commune.where("unaccent(lower(region)) = unaccent(lower(?))", z)
    if exact.exists?
      exact
    else
      pattern = "%#{sanitize_like(z)}%"
      Commune.where("unaccent(lower(region)) LIKE unaccent(lower(?))", pattern)
    end
  end

  def parse_min_population(raw)
    return nil if raw.blank?

    n = raw.to_i
    n.positive? ? n : nil
  end

  def parse_max_median_price_sqm(raw)
    return nil if raw.blank?

    n = raw.to_i
    n.positive? ? n : nil
  end

  def parse_budget_euros(raw)
    return nil if raw.blank?

    n = raw.to_i
    n.positive? ? n : nil
  end

  def apply_median_cap(relation, max_median)
    return relation if max_median.nil?

    relation.where.not(median_price_sqm: nil).where("#{effective_median_sql} <= ?", max_median)
  end

  def effective_median_sql
    <<~SQL.squish
      COALESCE(
        CASE
          WHEN median_price_sqm IS NOT NULL
               AND avg_price_sqm IS NOT NULL
               AND (
                 median_price_sqm < #{CommunePricing::MIN_PLAUSIBLE_PRICE_SQM}
                 OR median_price_sqm > #{CommunePricing::MAX_PLAUSIBLE_PRICE_SQM}
                 OR median_price_sqm < avg_price_sqm * #{CommunePricing::MEDIAN_AVG_RATIO_FLOOR}
               )
          THEN avg_price_sqm
          ELSE median_price_sqm
        END,
        median_price_sqm
      )
    SQL
  end

  def sanitize_like(value)
    ActiveRecord::Base.sanitize_sql_like(value.to_s)
  end

  def commune_payload(c, budget_euros: nil)
    median_raw = c.median_price_sqm
    median_effective = c.effective_median_price_sqm
    payload = {
      name: c.name,
      department: c.department,
      region: c.region,
      insee_code: c.insee_code,
      avg_price_sqm: c.avg_price_sqm&.round,
      median_price_sqm: median_effective&.round,
      median_price_sqm_raw: median_raw&.round,
      median_price_adjusted: c.median_price_suspect?,
      median_price_source: c.median_price_source.to_s,
      total_transactions: c.total_transactions,
      transactions_last_year: c.transactions_last_year,
      price_evolution_1y: c.price_evolution_1y&.round(2),
      price_evolution_3y: c.price_evolution_3y&.round(2),
      avg_rent_sqm: c.avg_rent_sqm&.round(2),
      rent_quality: c.rent_quality&.round(2),
      nb_obs_commune: c.nb_obs_commune&.round,
      population: c.population,
      superficie_km2: c.superficie_km2&.round(2),
      densite: c.densite,
      altitude_moyenne: c.altitude_moyenne,
      altitude_minimale: c.altitude_minimale,
      altitude_maximale: c.altitude_maximale,
      latitude_mairie: c.latitude_mairie&.round(6),
      longitude_mairie: c.longitude_mairie&.round(6),
      niveau_equipements_services: c.niveau_equipements_services,
      url_wikipedia: c.url_wikipedia,
      url_villedereve: c.url_villedereve
    }
    append_surface_for_budget!(payload, budget_euros, median_effective)
    payload
  end

  def append_surface_for_budget!(payload, budget_euros, median_effective)
    return if budget_euros.blank? || median_effective.blank?

    m = median_effective.to_d
    return unless m.positive?

    surface = (budget_euros.to_d / m).round(2).to_f
    payload[:surface_indicative_m2_pour_budget] = surface
    payload[:surface_indicative_note] =
      "ordre de grandeur indicatif (budget ÷ prix médian retenu), pas une surface de bien disponible"
  end

  def normalize_name(name)
    return name if name.nil? || name.empty?

    normalized = name.to_s.downcase.strip
    normalized = normalized.gsub(/[àáâãäå]/, "a")
      .gsub(/[èéêë]/, "e")
      .gsub(/[ìíîï]/, "i")
      .gsub(/[òóôõö]/, "o")
      .gsub(/[ùúûü]/, "u")
      .gsub(/[ç]/, "c")

    DEPARTMENT_MAPPING[normalized] || name
  end

  def apply_smart_sorting(records, sort_by)
    case sort_by
    when "price_asc"
      records.order(median_price_sqm: :asc)
    when "price_desc"
      records.order(median_price_sqm: :desc)
    when "transactions"
      records.order(transactions_last_year: :desc)
    when "evolution"
      records.order(price_evolution_1y: :desc)
    else
      records
        .where.not(transactions_last_year: nil)
        .order(transactions_last_year: :desc)
        .order(price_evolution_1y: :desc)
    end
  end
end
