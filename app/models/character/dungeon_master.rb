class Character::DungeonMaster < Character
  has_many :familiars, class_name: "Character::Familiar", foreign_key: :master_id, dependent: :destroy

  has_one :username, class_name: "Padlock::Username", foreign_key: :holder_id, dependent: :destroy

  has_one :password, -> { active }, class_name: "Padlock::Password", foreign_key: :holder_id, dependent: :destroy
  has_many :previous_passwords, -> { inactive }, class_name: "Padlock::Password", foreign_key: :holder_id, dependent: :destroy

  # led_ledgers identifies the ledgers that should be deleted when the character is deleted, because they own it. This
  # is a requirement for database higiene.
  has_many :led_ledgers, class_name: "Ledger", foreign_key: :leader_id, dependent: :destroy

  validates :master_id, presence: false
  validates :type, inclusion: %w[Character::DungeonMaster]
  validate :there_can_be_only_one_master

  def human?
    true
  end

  def dungeon_master?
    true
  end

  private

  def there_can_be_only_one_master
    errors.add(:type, :uniqueness) if master.any?
  end
end
