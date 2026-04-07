# frozen_string_literal: true

class Chat < ApplicationRecord
  has_many :messages, dependent: :destroy
  has_many :favorites, dependent: :destroy
  has_many :communes, through: :favorites

  validates :title, presence: true, length: { maximum: 100 }
  validates :visitor_token, presence: true
end
