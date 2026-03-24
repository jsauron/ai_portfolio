class AssistantController < ApplicationController
  protect_from_forgery with: :null_session

  def index
  end

  def chat
    user_input = params[:message]

    # Prompt pour OpenAI
    system_message = <<~MSG
      Tu es un assistant e-commerce.
      Si l'utilisateur demande un produit, appelle get_products().
      Si l'utilisateur veut commander, appelle create_order(nom_du_produit).
    MSG

    response = OpenAIClient.chat(
      parameters: {
        model: "gpt-4.1-mini",
        messages: [
          { role: "system", content: system_message },
          { role: "user", content: user_input }
        ]
      }
    )

    ai_reply = response.dig("choices", 0, "message", "content")

    final_reply = process_tools(ai_reply)

    render json: { reply: final_reply }
  end

  private

  # Tools MCP simulés
  def get_products
    Project.all.map { |p| p.title }.join(", ")
  end

  def create_order(product_name)
    "Commande pour #{product_name} créée 🚀"
  end

  # Process les réponses IA et déclenche les tools
  def process_tools(ai_reply)
    if ai_reply.include?("get_products()")
      "Voici nos produits : #{get_products}"
    elsif ai_reply.include?("create_order")
      product_name = ai_reply.match(/create_order\((.+)\)/)[1] rescue "produit inconnu"
      create_order(product_name)
    else
      ai_reply
    end
  end
end
