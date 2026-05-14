# frozen_string_literal: true

module UrbanAssist
  class FavoritesController < UrbanAssist::BaseController
    before_action :set_chat, only: [ :create ]

    def index
      @favorites = Favorite.joins(:chat)
        .where(chats: { visitor_token: urban_assist_visitor_token })
        .includes(:commune)
    end

    def create
      @favorite = @chat.favorites.build(favorite_params)

      if @favorite.save
        redirect_to urban_assist_root_path(chat_id: @chat.id), notice: "Commune ajoutée aux favoris"
      else
        redirect_to urban_assist_root_path(chat_id: @chat.id), alert: "Impossible d'ajouter aux favoris"
      end
    end

    def destroy
      @chat = urban_assist_chats.find(params[:chat_id])
      @favorite = @chat.favorites.find(params[:id])
      @favorite.destroy
      redirect_to urban_assist_favorites_path, notice: "Favori supprimé"
    end

    private

    def set_chat
      @chat = urban_assist_chats.find(params[:chat_id])
    end

    def favorite_params
      params.require(:favorite).permit(:commune_id, :note)
    end
  end
end
