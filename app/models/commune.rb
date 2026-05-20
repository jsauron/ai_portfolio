# frozen_string_literal: true

class Commune < ApplicationRecord
  include CommunePricing

  has_many :favorites, dependent: :destroy
  has_many :chats, through: :favorites
  has_many :dvf_transactions, foreign_key: :insee_code, primary_key: :insee_code, inverse_of: :commune,
                                 dependent: :delete_all
end
