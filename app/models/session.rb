class Session < ApplicationRecord
  has_secure_token :token, length: 64

  # IMPORTANT: Only humans are allowed to have Sessions, Familiar need to send their credentials on each request.
  belongs_to :character, -> { humans }, class_name: "Character", foreign_key: :character_id

  validates :character_id, presence: true
  validates :last_accessed_at, presence: true
  validate :character_must_be_human

  private

  def character_must_be_human
    return unless character_id.present?
    return if character.human?

    errors.add(:character, :non_human)
  end
end
