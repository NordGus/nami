class Padlock::Username < ApplicationRecord
  normalizes :key, with: ->(key) { key.strip.downcase }

  encrypts :key, deterministic: true, downcase: true

  belongs_to :holder, class_name: "Character", foreign_key: :holder_id, dependent: :destroy

  validates :key, presence: true, uniqueness: true
  validate :only_humans_have_usernames

  private

  def only_humans_have_usernames
    return unless holder_id.present?
    return if holder.type.in?(%w[Character::DungeonMaster Character::Adventurer])

    errors.add(:holder, :only_for_humans)
  end
end
