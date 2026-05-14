# frozen_string_literal: true

module UrbanAssist
  class ChatsController < UrbanAssist::BaseController
    before_action :set_chat, only: %i[destroy update]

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
