class Padlock::Invitation < ApplicationRecord
  SHELF_LIFE = 2.hours.freeze

  has_secure_token :key, length: 64

  belongs_to :holder, class_name: "Character", foreign_key: :holder_id, optional: true
  belongs_to :issuer, class_name: "Character", foreign_key: :issuer_id

  validates :holder_id, uniqueness: { allow_nil: true }
  validates :key, uniqueness: true
  validates :expires_at, presence: true
  validates :issuer_id, presence: true
  validate :can_only_be_issued_by_dungeon_master

  scope :available, -> { where(expires_at: Time.current.., holder_id: nil) }
  scope :expired, -> { where(expires_at: ...Time.current, holder_id: nil) }

  def expired?
    expired_at <= Time.current
  end

  def available?
    holder_id.nil? && !expired?
  end

  private

  def can_only_be_issued_by_dungeon_master
    return if issuer_id.nil?
    return if issuer.dungeon_master?

    errors.add(:issuer, :non_dungeon_master)
  end
end
