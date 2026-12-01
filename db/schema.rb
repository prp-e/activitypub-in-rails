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

ActiveRecord::Schema[8.1].define(version: 2026_12_01_195900) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "activity_pub_deliveries", force: :cascade do |t|
    t.bigint "activity_pub_follower_id", null: false
    t.jsonb "document", null: false
    t.string "activity_type", null: false
    t.integer "attempts", default: 0, null: false
    t.datetime "next_attempt_at", null: false
    t.datetime "delivered_at"
    t.datetime "failed_at"
    t.text "last_error"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["activity_pub_follower_id"], name: "index_activity_pub_deliveries_on_activity_pub_follower_id"
    t.index ["next_attempt_at", "id"], name: "pending_activity_pub_deliveries", where: "((delivered_at IS NULL) AND (failed_at IS NULL))"
  end

  create_table "activity_pub_followers", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.text "actor_id", null: false
    t.text "inbox_url", null: false
    t.text "follow_id", null: false
    t.datetime "revoked_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "actor_id", "follow_id"], name: "unique_remote_follow", unique: true
    t.index ["user_id", "actor_id"], name: "unique_active_remote_follower", unique: true, where: "(revoked_at IS NULL)"
    t.index ["user_id"], name: "index_activity_pub_followers_on_user_id"
  end

  create_table "posts", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.uuid "public_id", null: false
    t.text "body", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_at", "id"], name: "index_posts_on_created_at_and_id"
    t.index ["public_id"], name: "index_posts_on_public_id", unique: true
    t.index ["user_id"], name: "index_posts_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "username", limit: 30, null: false
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "activity_pub_private_key"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["username"], name: "index_users_on_username", unique: true
  end

  add_foreign_key "activity_pub_deliveries", "activity_pub_followers"
  add_foreign_key "activity_pub_followers", "users"
  add_foreign_key "posts", "users"
end
