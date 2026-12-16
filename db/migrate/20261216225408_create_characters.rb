class CreateCharacters < ActiveRecord::Migration[8.1]
  def change
    create_table :characters do |t|
      t.string :type, null: false, index: :characters_type_index
      t.string :name, null: false
      t.datetime :deleted_at, index: :characters_soft_deletion_index
      t.belongs_to :master_id, null: true, foreign_key: { to_table: :characters }

      t.timestamps
    end
  end
end
