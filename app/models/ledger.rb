class Ledger < ApplicationRecord
  belongs_to :leader, class_name: "Character", foreign_key: :leader_id

  has_many :sessions, dependent: :nullify

  has_rich_text :description

  validates :name, presence: true, uniqueness: { scope: :leader_id, conditions: -> { active } }
  validates :leader_id, presence: true
  validate :can_only_be_lead_by_humans

  scope :active, -> { where(deleted_at: nil) }
  scope :deleted, -> { where.not(deleted_at: nil) }
  scope :except_current, -> { where.not(id: Current.ledger&.id) }

  def deleted?
    deleted_at.present?
  end

  def soft_delete!
    return if deleted?

    transaction do
      update!(deleted_at: Time.current)
      sessions.update_all(ledger_id: nil)
    end

    OnDeletedJob.perform_later(self)
  end

  private

  def can_only_be_lead_by_humans
    return unless leader_id.present?
    return if leader.human?

    errors.add(:leader, :non_human)
  end
end
