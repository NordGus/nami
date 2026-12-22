class Session < ApplicationRecord
  SHELF_LIFE = 14.days.freeze

  has_secure_token :token, length: 64

  # IMPORTANT: Only humans are allowed to have Sessions, Familiar need to send their credentials on each request.
  belongs_to :character, -> { humans }, class_name: "Character", foreign_key: :character_id

  # This is for Web UI ease of maintenance
  belongs_to :ledger, -> { active }, class_name: "Ledger", foreign_key: :ledger_id, optional: true

  validates :character_id, presence: true
  validates :expires_at, presence: true, comparison: { greater_than: -> { Time.current } }
  validates :last_accessed_at, presence: true
  validate :character_must_be_human

  before_validation :set_expires_at, on: :create
  before_validation :set_last_accessed_at, on: :create

  after_create_commit :start_expiration_timer

  def activate_ledger!(ledger)
    update!(ledger:)
  end

  private

  def character_must_be_human
    return unless character_id.present?
    return if character.human?

    errors.add(:character, :non_human)
  end

  def set_expires_at
    self.expires_at = SHELF_LIFE.from_now
  end

  def set_last_accessed_at
    self.last_accessed_at ||= Time.current
  end

  def start_expiration_timer
    OnExpiredJob.set(wait_until: self.expires_at).perform_later(self)
  end
end
