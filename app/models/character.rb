class Character < ApplicationRecord
  has_many :sessions, class_name: "Session", foreign_key: :character_id, dependent: :destroy

  # The master of the Familiar, used to connect AI Agents or external applications
  belongs_to :master, class_name: "Character", foreign_key: :master_id, optional: true
  has_many :familiars, class_name: "Character", foreign_key: :master_id, dependent: :destroy

  has_one :username, class_name: "Padlock::Username", foreign_key: :holder_id, dependent: :destroy

  validates :name, presence: true
  validates :type, presence: true
  validate :prevent_cyclic_master_owner_relationship

  scope :humans, -> { where(type: %w[Character::Adventurer Character::DungeonMaster]) }
  scope :familiars, -> { where(type: %w[Character::Familiar]) }
  scope :active, -> { where(deleted_at: nil) }
  scope :deleted, -> { where.not(deleted_at: nil) }

  def human?
    false
  end

  def dungeon_master?
    false
  end

  def deleted?
    deleted_at.present?
  end

  def self.authenticate(username, password)
    human = Padlock::Password.includes(:username).active.authenticate_by(username: { key: username }, key: password)&.holder

    # I know this is weird but is the easiest way to prevent a possible race condition where the human character has been
    # deleted but the cleanup job has not run yet. I know I'm paranoid as fuck!
    human = nil if human.present? && human.deleted?

    Human::OnAuthenticatedJob.perform_later(human, Time.current)

    human
  end

  private

  def prevent_cyclic_master_owner_relationship
    errors.add(:master, :self_reference) if master.eql? self
  end
end
