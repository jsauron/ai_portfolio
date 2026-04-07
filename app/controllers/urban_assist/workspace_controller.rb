# frozen_string_literal: true

module UrbanAssist
  class WorkspaceController < UrbanAssist::BaseController
    def show
      if params[:chat_id].present?
        @chat = urban_assist_chats.find(params[:chat_id])
        @messages = @chat.messages.order(:created_at)
        @suggested_communes = Commune.where(id: session[:urban_assist_suggested_commune_ids] || [])
        @favorite_commune_ids = @chat.favorites.pluck(:commune_id)
      else
        @chat = nil
        @messages = []
        @suggested_communes = []
        @favorite_commune_ids = []
      end
    end
  end
end
