class Padlock::Password < ApplicationRecord
  SHELF_LIFE = 90.days.freeze
  SHELF_LIFE_WARNING = 10.days.freeze
  HISTORY_SIZE = 5.freeze

  has_secure_password :key

  belongs_to :holder, class_name: "Character", foreign_key: :holder_id
  belongs_to :replaced_by, class_name: "Padlock::Password", foreign_key: :replaced_by_id, optional: true

  has_one :username, class_name: "Padlock::Username", through: :holder
  has_one :previous_password, class_name: "Padlock::Password", foreign_key: :replaced_by_id

  validates :holder_id, presence: true
  validates :replaced_by_id, presence: true, uniqueness: true, if: :replaced_by_id
  validate :only_humans_have_passwords
  # TODO: add uniqueness validation in character history

  scope :active, -> { where(replaced_by_id: nil) }
  scope :inactive, -> { where.not(replaced_by_id: nil) }
  # A Padlock::Password is considered expired if it is also active, inactive Padlock::Password are not considered expired
  # because they've already replaced.
  scope :expired, -> { active.where(expires_at: ..Time.current) }
  scope :next_to_expire, -> { active.where(expired_at: ..SHELF_LIFE_WARNING.from_now) }

  after_initialize :set_last_usage
  before_validation :set_expiration_time, on: :create

  def used!
    update!(last_used_at: Time.current)
  end

  def expired?
    expires_at <= Time.current
  end

  def next_to_expire?
    expires_at <= SHELF_LIFE_WARNING.from_now
  end

  private

  def set_last_usage
    self.last_used_at = Time.current
  end

  def set_expiration_time
    self.expires_at = SHELF_LIFE.from_now
  end

  def only_humans_have_passwords
    return unless holder_id.present?
    return if holder.type.in?(%w[Character::DungeonMaster Character::Adventurer])

    errors.add(:holder, :only_for_humans)
  end
end
