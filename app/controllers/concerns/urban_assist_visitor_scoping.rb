# frozen_string_literal: true

# Scoping Urban Assist sans compte : un jeton opaque en session relie les chats / favoris
# au navigateur (équivalent démo « invité »).
module UrbanAssistVisitorScoping
  extend ActiveSupport::Concern

  SESSION_KEY = :urban_assist_visitor_token

  included do
    before_action :ensure_urban_assist_visitor_token
    before_action :urban_assist_load_sidebar
  end

  private

  def ensure_urban_assist_visitor_token
    session[SESSION_KEY] ||= SecureRandom.uuid
  end

  def urban_assist_visitor_token
    session[SESSION_KEY]
  end

  def urban_assist_chats
    Chat.where(visitor_token: urban_assist_visitor_token)
  end

  def urban_assist_load_sidebar
    @chats = urban_assist_chats.order(updated_at: :desc)
    @favorites = Favorite.joins(:chat)
      .where(chats: { visitor_token: urban_assist_visitor_token })
      .includes(:commune)
  end
end
