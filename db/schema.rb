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

ActiveRecord::Schema[8.0].define(version: 2026_12_10_234200) do
  create_table "bands", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "name", null: false
    t.string "city", null: false
    t.string "genre", null: false
    t.integer "members", default: 1, null: false
    t.text "bio"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["city"], name: "index_bands_on_city"
    t.index ["genre"], name: "index_bands_on_genre"
    t.index ["user_id"], name: "index_bands_on_user_id", unique: true
  end

  create_table "bookings", force: :cascade do |t|
    t.integer "slot_id", null: false
    t.integer "band_id", null: false
    t.date "date", null: false
    t.string "initiated_by", null: false
    t.string "status", default: "pending", null: false
    t.text "message"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["band_id", "date"], name: "one_accepted_booking_per_band_per_date", unique: true, where: "status = 'accepted'"
    t.index ["band_id"], name: "index_bookings_on_band_id"
    t.index ["slot_id", "band_id"], name: "index_bookings_on_slot_id_and_band_id", unique: true
    t.index ["slot_id"], name: "index_bookings_on_slot_id"
    t.index ["slot_id"], name: "one_accepted_booking_per_slot", unique: true, where: "status = 'accepted'"
  end

  create_table "sessions", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "slots", force: :cascade do |t|
    t.integer "venue_id", null: false
    t.date "date", null: false
    t.integer "fee_clp", default: 0, null: false
    t.string "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["date"], name: "index_slots_on_date"
    t.index ["venue_id", "date"], name: "index_slots_on_venue_id_and_date", unique: true
    t.index ["venue_id"], name: "index_slots_on_venue_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
  end

  create_table "venues", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "name", null: false
    t.string "city", null: false
    t.integer "capacity", null: false
    t.text "bio"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["city"], name: "index_venues_on_city"
    t.index ["user_id"], name: "index_venues_on_user_id", unique: true
  end

  add_foreign_key "bands", "users"
  add_foreign_key "bookings", "bands"
  add_foreign_key "bookings", "slots"
  add_foreign_key "sessions", "users"
  add_foreign_key "slots", "venues"
  add_foreign_key "venues", "users"
end
