class Character < ApplicationRecord
  # The master of the Familiar, used to connect AI Agents or external applications
  belongs_to :master, class_name: "Character", foreign_key: :master_id, optional: true
  has_many :familiars, class_name: "Character", foreign_key: :master_id, dependent: :destroy

  validates :name, presence: true
  validates :type, presence: true
  validate :prevent_cyclic_master_owner_relationship

  scope :humans, -> { where(master_id: nil) }
  scope :familiars, -> { where.not(master_id: nil) }
  scope :active, -> { where(deleted_at: nil) }
  scope :deleted, -> { where.not(deleted_at: nil) }

  private

  def prevent_cyclic_master_owner_relationship
    errors.add(:master, :self_reference) if master.eql? self
  end
end
