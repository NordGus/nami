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

ActiveRecord::Schema[8.1].define(version: 2026_12_24_112630) do
  create_table "action_text_rich_texts", force: :cascade do |t|
    t.string "name", null: false
    t.text "body"
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["record_type", "record_id", "name"], name: "index_action_text_rich_texts_uniqueness", unique: true
  end

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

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

  create_table "ledgers", force: :cascade do |t|
    t.string "name", null: false
    t.integer "leader_id", null: false
    t.datetime "deleted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["deleted_at"], name: "ledgers_deleted_at_index"
    t.index ["leader_id"], name: "index_ledgers_on_leader_id"
    t.index ["name", "leader_id"], name: "ledgers_name_uniqueness_constraint", unique: true, where: "deleted_at IS NULL"
  end

  create_table "padlock_invitations", force: :cascade do |t|
    t.string "key", null: false
    t.integer "holder_id"
    t.integer "issuer_id", null: false
    t.datetime "expires_at", null: false
    t.datetime "accepted_at"
    t.datetime "deleted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["accepted_at"], name: "padlock_invitations_accepted_at_index"
    t.index ["deleted_at"], name: "padlock_invitations_deleted_at_index"
    t.index ["expires_at"], name: "padlock_invitations_expires_at_index"
    t.index ["holder_id"], name: "index_padlock_invitations_on_holder_id"
    t.index ["holder_id"], name: "padlock_invitations_holder_uniqueness_contraint", unique: true, where: "holder_id IS NOT NULL"
    t.index ["issuer_id"], name: "index_padlock_invitations_on_issuer_id"
    t.index ["key"], name: "padlock_invitations_key_uniqueness_constraint", unique: true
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
    t.integer "ledger_id"
    t.string "token", null: false
    t.index ["character_id"], name: "index_sessions_on_character_id"
    t.index ["last_accessed_at"], name: "sessions_last_accessed_at_index"
    t.index ["ledger_id"], name: "index_sessions_on_ledger_id"
    t.index ["token"], name: "sessions_token_uniqueness_index", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "characters", "characters", column: "master_id"
  add_foreign_key "ledgers", "characters", column: "leader_id"
  add_foreign_key "padlock_invitations", "characters", column: "holder_id"
  add_foreign_key "padlock_invitations", "characters", column: "issuer_id"
  add_foreign_key "padlock_passwords", "characters", column: "holder_id"
  add_foreign_key "padlock_passwords", "padlock_passwords", column: "replaced_by_id"
  add_foreign_key "padlock_usernames", "characters", column: "holder_id"
  add_foreign_key "sessions", "characters"
  add_foreign_key "sessions", "ledgers"
end
