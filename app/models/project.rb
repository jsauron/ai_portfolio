# frozen_string_literal: true

class Project < ApplicationRecord
  include Hashid::Rails

  validates :title, :description, :content, presence: true
end
