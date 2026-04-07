# frozen_string_literal: true

class Chat < ApplicationRecord
  has_many :messages, dependent: :destroy
  has_many :favorites, dependent: :destroy
  has_many :communes, through: :favorites

  validates :title, presence: true, length: { maximum: 100 }
  validates :visitor_token, presence: true

  # Dernières lignes seulement (évite de charger des milliers de messages en mémoire).
  def messages_for_display(limit = UrbanAssist::Limits::DISPLAY_MESSAGES)
    ids = messages.order(created_at: :desc).limit(limit).pluck(:id)
    messages.where(id: ids).order(created_at: :asc)
  end
end
