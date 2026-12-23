class Padlock::Password < ApplicationRecord
  SHELF_LIFE = 90.days.freeze
  SHELF_LIFE_WARNING = 10.days.freeze
  HISTORY_SIZE = 5.freeze

  has_secure_password :key

  belongs_to :holder, class_name: "Character", foreign_key: :holder_id
  belongs_to :replaced_by, class_name: "Padlock::Password", foreign_key: :replaced_by_id, optional: true

  has_one :username, class_name: "Padlock::Username", through: :holder, source: :username
  has_one :previous_password, class_name: "Padlock::Password", foreign_key: :replaced_by_id

  validates :holder_id, presence: true
  validates :replaced_by_id, uniqueness: { allow_nil: true }
  validate :only_humans_have_passwords
  # TODO: add uniqueness validation in character history

  scope :active, -> { where(replaced_by_id: nil) }
  scope :inactive, -> { where.not(replaced_by_id: nil) }
  # A Padlock::Password is considered expired if it is also active, inactive Padlock::Password are not considered expired
  # because they've already replaced.
  scope :expired, -> { active.where(expires_at: ..Time.current) }
  scope :next_to_expire, -> { active.where(expires_at: ..SHELF_LIFE_WARNING.from_now) }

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

  # @return [Padlock::Password]
  def replace_with(key, key_confirmation)
    replacement_password = Padlock::Password.new(
      key:,
      key_confirmation:,
      holder_id:,
      last_used_at: Time.current,
      expires_at: SHELF_LIFE.from_now
    )

    transaction do
      replacement_password.save!

      update!(
        replaced_by: replacement_password,
        replaced_at: Time.current
      )
    end

    replacement_password
  rescue ActiveRecord::RecordInvalid
    replacement_password
  end

  private

  def set_expiration_time
    self.expires_at = SHELF_LIFE.from_now
  end

  def only_humans_have_passwords
    return unless holder_id.present?
    return if holder.type.in?(%w[Character::DungeonMaster Character::Adventurer])

    errors.add(:holder, :only_for_humans)
  end
end
