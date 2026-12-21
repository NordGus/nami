# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_20_002335) do
  create_table "characters", force: :cascade do |t|
    t.string "type", null: false
    t.string "name", null: false
    t.datetime "deleted_at"
    t.integer "master_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["deleted_at"], name: "index_characters_on_deleted_at"
    t.index ["master_id"], name: "index_characters_on_master_id"
    t.index ["type"], name: "characters_dungeon_master_uniqueness", unique: true, where: "type = 'Character::DungeonMaster'"
    t.index ["type"], name: "index_characters_on_type"
  end

  create_table "padlock_passwords", force: :cascade do |t|
    t.integer "holder_id", null: false
    t.integer "replaced_by_id"
    t.string "key_digest", null: false
    t.datetime "expires_at", null: false
    t.datetime "replaced_at"
    t.datetime "last_used_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["expires_at"], name: "padlock_passwords_expires_at_index"
    t.index ["holder_id"], name: "index_padlock_passwords_on_holder_id"
    t.index ["replaced_at"], name: "padlock_passwords_replaced_at_index"
    t.index ["replaced_by_id"], name: "index_padlock_passwords_on_replaced_by_id"
    t.index ["replaced_by_id"], name: "padlock_passwords_replaced_by_id_constraint", unique: true, where: "replaced_by_id IS NOT NULL"
  end

  create_table "padlock_usernames", force: :cascade do |t|
    t.text "key", null: false
    t.datetime "last_used_at"
    t.integer "holder_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["holder_id"], name: "index_padlock_usernames_on_holder_id"
    t.index ["holder_id"], name: "padlock_usernames_holder_uniqueness_index", unique: true
    t.index ["key"], name: "padlock_usernames_key_index", unique: true
  end

  create_table "sessions", force: :cascade do |t|
    t.integer "character_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "last_accessed_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "expires_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["character_id"], name: "index_sessions_on_character_id"
    t.index ["last_accessed_at"], name: "sessions_last_accessed_at_index"
  end

  add_foreign_key "characters", "characters", column: "master_id"
  add_foreign_key "padlock_passwords", "characters", column: "holder_id"
  add_foreign_key "padlock_passwords", "padlock_passwords", column: "replaced_by_id"
  add_foreign_key "padlock_usernames", "characters", column: "holder_id"
  add_foreign_key "sessions", "characters"
end
