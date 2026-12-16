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

ActiveRecord::Schema[8.1].define(version: 2026_12_16_100004) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "cars", force: :cascade do |t|
    t.string "make", null: false
    t.string "model", null: false
    t.integer "year", null: false
    t.bigint "price_cents", null: false
    t.string "status", default: "available", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "dealer_id", null: false
    t.datetime "stale_at"
    t.index ["dealer_id"], name: "index_cars_on_dealer_id"
    t.index ["make", "price_cents"], name: "index_cars_on_make_and_price_cents"
  end

  create_table "dealers", force: :cascade do |t|
    t.string "name", null: false
    t.string "city", null: false
    t.string "phone", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["city"], name: "index_dealers_on_city"
  end

  create_table "inspections", force: :cascade do |t|
    t.bigint "car_id", null: false
    t.string "result", null: false
    t.integer "score", null: false
    t.datetime "inspected_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "external_id"
    t.index ["car_id"], name: "index_inspections_on_car_id"
    t.index ["external_id"], name: "index_inspections_on_external_id", unique: true
  end

  create_table "price_alerts", force: :cascade do |t|
    t.bigint "car_id", null: false
    t.string "email", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["car_id", "email"], name: "index_price_alerts_on_car_id_and_email", unique: true
    t.index ["car_id"], name: "index_price_alerts_on_car_id"
  end

  create_table "price_drops", force: :cascade do |t|
    t.bigint "car_id", null: false
    t.bigint "old_price_cents", null: false
    t.bigint "new_price_cents", null: false
    t.datetime "notified_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["car_id"], name: "index_price_drops_on_car_id"
  end

  create_table "users", force: :cascade do |t|
    t.bigint "dealer_id", null: false
    t.string "email", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["dealer_id"], name: "index_users_on_dealer_id"
    t.index ["email"], name: "index_users_on_email", unique: true
  end

  add_foreign_key "cars", "dealers"
  add_foreign_key "inspections", "cars"
  add_foreign_key "price_alerts", "cars"
  add_foreign_key "price_drops", "cars"
  add_foreign_key "users", "dealers"
end
