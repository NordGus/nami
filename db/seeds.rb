# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

unless Rails.env.production?
  adventurer = Character.find_active_human_by_username("adventurer@example.com") ||
    Character::Adventurer.create!(name: "Development Adventurer")

  adventurer.create_username!(key: "adventurer@example.com", last_used_at: Time.current) unless adventurer.username.present?
  adventurer.create_password!(key: "password123", key_confirmation: "password123") unless adventurer.password.present?

  [
    { name: "Personal Finances", description: "<p>Everyday personal income, bills, and savings.</p>" },
    { name: "Party Treasury", description: "<p>Shared expenses and campaign upkeep.</p>" }
  ].each do |attributes|
    ledger = adventurer.led_ledgers.active.find_or_initialize_by(name: attributes[:name])
    ledger.description = attributes[:description] if ledger.new_record?
    ledger.save!
  end
end
