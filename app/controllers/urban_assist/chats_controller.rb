# frozen_string_literal: true

module UrbanAssist
  class ChatsController < UrbanAssist::BaseController
    before_action :set_chat, only: %i[show destroy update]

    def index
      @chats = urban_assist_chats.order(updated_at: :desc)
    end

    def show
      @messages = @chat.messages.order(created_at: :asc)
      @suggested_communes = Commune.where(id: session[:urban_assist_suggested_commune_ids] || [])
      @favorite_commune_ids = @chat.favorites.pluck(:commune_id)
    end

    def update
      if @chat.update(chat_params)
        redirect_back fallback_location: urban_assist_root_path, notice: "Titre modifié"
      else
        redirect_back fallback_location: urban_assist_root_path, alert: "Titre invalide"
      end
    end

    def destroy
      @chat.destroy
      redirect_to urban_assist_root_path, notice: "Conversation supprimée"
    end

    private

    def chat_params
      params.require(:chat).permit(:title)
    end

    def set_chat
      @chat = urban_assist_chats.find(params[:id])
    end
  end
end
