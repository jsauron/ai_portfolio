class AssistantController < ApplicationController
  def index
  end

  def chat
    user_input = params[:message].presence || params.dig(:assistant, :message).to_s.strip
    if user_input.blank?
      return render json: { reply: "Message vide." }, status: :unprocessable_entity
    end

    system_message = <<~MSG
      Tu es un assistant e-commerce.
      Si l'utilisateur demande un produit, appelle get_products().
      Si l'utilisateur veut commander, appelle create_order(nom_du_produit).
    MSG

    begin
      chat = build_chat(system_message)
      assistant_message = chat.ask(user_input)
      ai_reply = assistant_message.content.to_s
      final_reply = process_tools(ai_reply)

      render json: { reply: final_reply }
    rescue StandardError => e
      Rails.logger.error("[Assistant] #{e.class}: #{e.message}\n#{e.backtrace&.first(5)&.join("\n")}")
      msg = if Rails.env.development? || Rails.env.test?
        "Erreur IA : #{e.message}"
      else
        "Une erreur est survenue. Réessaie dans quelques instants."
      end
      render json: { reply: msg }, status: :bad_gateway
    end
  end

  private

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
      RubyLLM.chat(model: model, assume_model_exists: true).with_instructions(system_message)
    else
      RubyLLM.chat(model: model).with_instructions(system_message)
    end
  end

  def get_products
    Project.all.map { |p| p.title }.join(", ")
  end

  def create_order(product_name)
    "Commande pour #{product_name} créée 🚀"
  end

  def process_tools(ai_reply)
    return "" if ai_reply.blank?

    if ai_reply.include?("get_products()")
      "Voici nos produits : #{get_products}"
    elsif ai_reply.include?("create_order")
      m = ai_reply.match(/create_order\((.+)\)/)
      product_name = m ? m[1] : "produit inconnu"
      create_order(product_name)
    else
      ai_reply
    end
  end
end
