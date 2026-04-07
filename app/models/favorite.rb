# frozen_string_literal: true

class Favorite < ApplicationRecord
  belongs_to :chat
  belongs_to :commune
end
