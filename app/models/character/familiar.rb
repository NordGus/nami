class Character::Familiar < Character
  belongs_to :master, class_name: "Character", foreign_key: :master_id, optional: false

  validates :master_id, presence: true
  validates :type, inclusion: %w[Character::Familiar]
end
