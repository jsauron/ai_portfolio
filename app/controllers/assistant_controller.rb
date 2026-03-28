class AssistantController < ApplicationController
  helper_method :catalog_crud_enabled?

  def index
    session.delete(:assistant_catalog_ctx)
    @catalog_products = CatalogProduct.order(:category, :name)
    @demo_orders = DemoOrder.includes(demo_order_items: :catalog_product).order(created_at: :desc)
    @catalog_categories = CatalogProduct.distinct_categories
    @catalog_product = CatalogProduct.new
    @demo_order_statuses = DemoOrder.distinct_statuses
    @demo_order = DemoOrder.new(
      carrier: DemoOrder::KNOWN_CARRIERS.first,
      status: @demo_order_statuses.first
    )
  end

  def create_catalog_product
    unless catalog_crud_enabled?
      redirect_to assistant_path, alert: "Action non autorisée." and return
    end

    attrs = catalog_product_params.to_h
    price_euros = params.dig(:catalog_product, :price_euros).to_s.tr(",", ".").to_f
    attrs[:price_cents] = (price_euros * 100).round
    week_ca_euros = params.dig(:catalog_product, :week_revenue_euros).to_s.tr(",", ".").to_f
    attrs[:week_revenue_cents] = (week_ca_euros * 100).round
    attrs[:week_units] ||= 0
    attrs[:conversion_rate] ||= 0

    cats = CatalogProduct.distinct_categories
    if cats.any? && attrs[:category].present? && !cats.include?(attrs[:category])
      redirect_to assistant_path, alert: "Choisis une catégorie parmi celles du catalogue." and return
    end

    @catalog_product = CatalogProduct.new(attrs)

    if @catalog_product.save
      redirect_to assistant_path, notice: "Produit #{@catalog_product.sku} ajouté au catalogue."
    else
      redirect_to assistant_path, alert: @catalog_product.errors.full_messages.to_sentence
    end
  end

  def destroy_catalog_product
    unless catalog_crud_enabled?
      redirect_to assistant_path, alert: "Action non autorisée." and return
    end

    product = CatalogProduct.find(params[:id])
    sku = product.sku
    product.destroy!
    redirect_to assistant_path, notice: "Produit #{sku} retiré du catalogue."
  rescue ActiveRecord::RecordNotFound
    redirect_to assistant_path, alert: "Produit introuvable."
  end

  def create_demo_order
    unless catalog_crud_enabled?
      redirect_to assistant_path, alert: "Action non autorisée." and return
    end

    product_id = params.dig(:demo_order, :catalog_product_id)
    qty = params.dig(:demo_order, :quantity).to_i
    product = CatalogProduct.find_by(id: product_id)

    unless product && qty.positive?
      redirect_to assistant_path, alert: "Choisis un produit et une quantité valides." and return
    end

    if qty > product.stock_quantity
      redirect_to assistant_path, alert: "Stock insuffisant pour #{product.sku} (#{product.stock_quantity} dispo)." and return
    end

    attrs = demo_order_params.to_h
    allowed_statuses = DemoOrder.distinct_statuses
    if attrs[:status].present? && !allowed_statuses.include?(attrs[:status])
      redirect_to assistant_path, alert: "Statut de commande invalide." and return
    end

    order_number = nil
    DemoOrder.transaction do
      order = DemoOrder.new(attrs)
      order.save!
      order_number = order.order_number
      DemoOrderItem.create!(demo_order: order, catalog_product: product, quantity: qty)
    end
    redirect_to assistant_path, notice: "Commande #{order_number} créée."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to assistant_path, alert: e.record.errors.full_messages.to_sentence
  end

  def chat
    user_input = params[:message].presence || params.dig(:assistant, :message).to_s.strip

    message = params[:message].to_s.downcase

    # Détection commandes simples pour l’IA
    if message =~ /tenue.*(running|trail)/
      tags = message.scan(/running|trail/).uniq
      budget = {}
  
      # Extraction budget : "moins de 70 €", "plus de 30 €", "entre 30 et 70 €"
      if message =~ /moins de (\d+)\s*€/
        budget[:max] = $1.to_i
      end
      if message =~ /plus de (\d+)\s*€/
        budget[:min] = $1.to_i
      end
      if message =~ /entre (\d+)\s*et\s*(\d+)\s*€/
        budget[:min] = $1.to_i
        budget[:max] = $2.to_i
      end
  
      products = CatalogProduct.recommend_outfit(tags: tags, budget: budget)
  
      if products.any?
        reply = products.map { |p| "#{p.sku} — #{p.name} (#{sprintf('%.2f €', p.price_euros)})" }.join("\n")
      else
        reply = "Aucun produit ne correspond à ces critères."
      end
  
      render json: { reply: reply }
      return
    end

    if user_input.blank?
      return render json: { reply: "Message vide." }, status: :unprocessable_entity
    end

    merged = merge_catalog_message(user_input)
    system_message = business_agent_system_prompt

    begin
      chat = build_chat(system_message)
      assistant_message = chat.ask(merged)
      ai_reply = assistant_message.content.to_s
      final_reply = BusinessAssistantTools.enhance(
        user_message: user_input,
        merged_message: merged,
        ai_reply: ai_reply
      )
      update_assistant_session_context!(user_input, merged, final_reply)

      render json: { reply: final_reply }
    rescue RubyLLM::UnauthorizedError, RubyLLM::ForbiddenError, RubyLLM::PaymentRequiredError => e
      Rails.logger.error("[Assistant] LLM refusé (#{e.class}): #{e.message}")
      final_reply = BusinessAssistantTools.enhance(
        user_message: user_input,
        merged_message: merged,
        ai_reply: ""
      )
      if final_reply.blank?
        final_reply = llm_auth_failure_hint(e)
      end
      update_assistant_session_context!(user_input, merged, final_reply) if final_reply.present?
      render json: { reply: final_reply }, status: :ok
    rescue StandardError => e
      Rails.logger.error("[Assistant] #{e.class}: #{e.message}\n#{e.backtrace&.first(8)&.join("\n")}")
      msg = if Rails.env.development? || Rails.env.test?
        "Erreur IA : #{e.message}"
      else
        "Une erreur est survenue. Réessaie dans quelques instants."
      end
      render json: { reply: msg }, status: :bad_gateway
    end
  end

  private

  def llm_auth_failure_hint(error)
    base = "L’API OpenAI a refusé l’accès (#{error.class.name.demodulize}). "
    base += "Vérifie OPENAI_API_KEY (sans guillemets ni espace parasite), la facturation et les limites du projet sur https://platform.openai.com "
    base += "et qu’OPENAI_API_BASE ne pointe pas vers un mauvais endpoint. "
    base += "Si la clé a été exposée publiquement, régénère-en une nouvelle."
    base
  end

  def catalog_crud_enabled?
    Rails.env.development? || Rails.env.test? || ENV["ASSISTANT_CATALOG_CRUD"].to_s == "true"
  end

  def merge_catalog_message(raw)
    r = raw.to_s.strip
    ctx = session[:assistant_catalog_ctx].to_s
    return r if ctx.blank?

    # Salutations / politesse : ne pas recoller l’historique (sinon prix + produits restent actifs pour les heuristiques).
    return r if short_followup?(r) && BusinessAssistantTools.social_conversation_only?(r)

    # Nouveau sujet (stocks, tops, catalogue…) : éviter qu’un ORD- resté en session prenne le pas.
    return r if short_followup?(r) && BusinessAssistantTools.topic_switch_message?(r)

    if short_followup?(r) && BusinessAssistantTools.price_refinement_message?(r)
      merged = "#{BusinessAssistantTools.strip_budget_phrases(ctx)} #{r}".squish
    elsif short_followup?(r)
      merged = "#{ctx} #{r}".squish
    else
      merged = r
    end
    merged
  end

  def short_followup?(text)
    text.to_s.length < 120
  end

  def update_assistant_session_context!(user_input, merged, final_reply)
    session[:assistant_catalog_ctx] = merged.truncate(400)
  end

  def business_agent_system_prompt
    <<~MSG
      Tu es un assistant shopping en ligne pour une boutique de démo : ton est cordial, clair et efficace (comme un vendeur accueillant en magasin). Réponds en français.
      N'utilise pas de Markdown : pas d'étoiles, pas de backticks, pas de titres #.

      Si l'utilisateur fait seulement une politesse, une salutation ou demande comment tu vas (« ça va », « tu vas bien », « merci », etc.) sans parler de produit, budget ou commande : réponds brièvement et naturellement, sans aucune ligne TOOL:.

      Base de démo branchée sur le catalogue, les stocks et les commandes fictives.
      Quand tu dois interroger les données réelles, termine ta réponse par une seule ligne exacte du type (jamais deux lignes TOOL: dans la même réponse) :
      TOOL:catalog_search(requête utilisateur)
      ou TOOL:order_status(ORD-2024-1042)
      ou TOOL:stock_outages()
      ou TOOL:weekly_top_products()
      ou TOOL:outfit_recommendation()
      ou TOOL:catalog_products()

      Pour une recherche produit (chaussures, running, « paire », budget en €), utilise uniquement TOOL:catalog_search avec la phrase complète de l'utilisateur — pas weekly_top_products.
      Avant la ligne TOOL:catalog_search, rédige toujours 2 à 4 phrases en français : accroche cordiale, reformule la demande (type de produit, usage, budget en € si présent), puis une courte transition du type « voici ce qui ressort du catalogue ». Ne te contente pas d'une seule ligne avant le TOOL:.
      weekly_top_products sert seulement si l'utilisateur demande explicitement les tops / performances / ventes de la semaine.
    MSG
  end

  def github_pat?
    ENV["OPENAI_API_KEY"].to_s.start_with?("github_pat_")
  end

  def chat_model
    if github_pat?
      ENV.fetch("OPENAI_MODEL", "openai/gpt-4o")
    else
      ENV.fetch("OPENAI_MODEL", "gpt-4.1-mini")
    end
  end

  def build_chat(system_message)
    model = chat_model
    if github_pat?
      RubyLLM.chat(model: model, provider: :openai, assume_model_exists: true).with_instructions(system_message)
    else
      RubyLLM.chat(model: model).with_instructions(system_message)
    end
  end

  def catalog_product_params
    h = params.require(:catalog_product).permit(
      :name, :category, :stock_quantity, :style_tags,
      :week_units, :conversion_rate
    )
    h[:week_units] = h[:week_units].presence&.to_i || 0
    h[:conversion_rate] = h[:conversion_rate].presence&.to_f || 0
    h
  end

  def demo_order_params
    params.require(:demo_order).permit(
      :carrier, :status, :eta, :destination_city
    )
  end
end
