# frozen_string_literal: true

FactoryBot.define do
  factory :chat do
    sequence(:title) { |n| "Conversation #{n}" }
    visitor_token { SecureRandom.uuid }
  end

  factory :message do
    chat
    role { "user" }
    sequence(:content) { |n| "Message #{n}" }
  end

  factory :commune do
    sequence(:insee_code) { |n| format("%05d", n) }
    sequence(:name) { |n| "Commune #{n}" }
    department { "31" }
    region { "Occitanie" }
    avg_price_sqm { 2500 }
  end
end
