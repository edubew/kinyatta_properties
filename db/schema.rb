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

ActiveRecord::Schema[8.1].define(version: 2026_12_28_064023) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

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

  create_table "contacts", force: :cascade do |t|
    t.bigint "agent_id", null: false
    t.string "name", null: false
    t.string "phone", null: false
    t.string "email"
    t.string "contact_type", default: "buyer", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "stage", default: "new_lead", null: false
    t.string "source", default: "other", null: false
    t.string "lost_reason"
    t.datetime "stage_changed_at"
    t.datetime "converted_at"
    t.index ["agent_id", "phone"], name: "index_contacts_on_agent_id_and_phone", unique: true
    t.index ["stage"], name: "index_contacts_on_stage"
  end

  create_table "enquiries", force: :cascade do |t|
    t.bigint "property_id"
    t.string "name", null: false
    t.string "phone", null: false
    t.string "email"
    t.text "message"
    t.string "status", default: "pending", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "contact_id"
    t.string "interest"
    t.string "property_kind"
    t.string "areas"
    t.string "budget"
    t.integer "min_bedrooms"
    t.string "timeline"
    t.index ["contact_id"], name: "index_enquiries_on_contact_id"
    t.index ["property_id"], name: "index_enquiries_on_property_id"
    t.index ["status"], name: "index_enquiries_on_status"
  end

  create_table "follow_ups", force: :cascade do |t|
    t.bigint "contact_id", null: false
    t.bigint "enquiry_id"
    t.string "title", null: false
    t.text "notes"
    t.date "due_on", null: false
    t.string "status", default: "pending", null: false
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["contact_id", "status"], name: "index_follow_ups_on_contact_id_and_status"
    t.index ["contact_id"], name: "index_follow_ups_on_contact_id"
    t.index ["due_on", "status"], name: "index_follow_ups_on_due_on_and_status"
    t.index ["enquiry_id"], name: "index_follow_ups_on_enquiry_id"
  end

  create_table "interactions", force: :cascade do |t|
    t.bigint "contact_id", null: false
    t.bigint "user_id"
    t.bigint "enquiry_id"
    t.string "kind", null: false
    t.text "body"
    t.string "from_stage"
    t.string "to_stage"
    t.datetime "occurred_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["contact_id", "occurred_at"], name: "index_interactions_on_contact_id_and_occurred_at"
    t.index ["contact_id"], name: "index_interactions_on_contact_id"
    t.index ["enquiry_id"], name: "index_interactions_on_enquiry_id"
    t.index ["user_id"], name: "index_interactions_on_user_id"
  end

  create_table "listing_requests", force: :cascade do |t|
    t.string "name", null: false
    t.string "phone", null: false
    t.string "email"
    t.string "kind", null: false
    t.string "purpose", default: "sale", null: false
    t.string "location", null: false
    t.bigint "price"
    t.text "details"
    t.string "status", default: "pending", null: false
    t.text "admin_notes"
    t.bigint "assigned_agent_id"
    t.bigint "property_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["assigned_agent_id"], name: "index_listing_requests_on_assigned_agent_id"
    t.index ["property_id"], name: "index_listing_requests_on_property_id", unique: true
    t.index ["status", "created_at"], name: "index_listing_requests_on_status_and_created_at"
  end

  create_table "notification_deliveries", force: :cascade do |t|
    t.bigint "notification_id", null: false
    t.string "channel", null: false
    t.string "status", default: "pending", null: false
    t.integer "attempts", default: 0, null: false
    t.string "destination"
    t.string "provider_reference"
    t.text "detail"
    t.datetime "sent_at"
    t.datetime "claimed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["notification_id", "channel"], name: "index_notification_deliveries_on_notification_id_and_channel", unique: true
    t.index ["status", "created_at"], name: "index_notification_deliveries_on_status_and_created_at"
  end

  create_table "notifications", force: :cascade do |t|
    t.bigint "recipient_id", null: false
    t.string "kind", null: false
    t.string "subject_type", null: false
    t.bigint "subject_id", null: false
    t.datetime "read_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["recipient_id", "kind", "subject_type", "subject_id"], name: "index_notifications_on_recipient_and_subject", unique: true
    t.index ["subject_type", "subject_id"], name: "index_notifications_on_subject_type_and_subject_id"
  end

  create_table "properties", force: :cascade do |t|
    t.string "title", null: false
    t.string "kind", null: false
    t.string "status", default: "draft", null: false
    t.string "purpose", default: "sale", null: false
    t.bigint "price"
    t.string "location", null: false
    t.text "description"
    t.date "confirmed_available_on"
    t.integer "bedrooms"
    t.integer "bathrooms"
    t.integer "parking_spaces"
    t.integer "floor_area_sqm"
    t.decimal "land_size", precision: 10, scale: 3
    t.string "land_size_unit"
    t.string "title_type"
    t.string "road_access"
    t.boolean "has_water"
    t.boolean "has_electricity"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "agent_id", null: false
    t.bigint "cover_photo_id"
    t.date "title_searched_on"
    t.date "site_visited_on"
    t.date "seller_verified_on"
    t.index ["agent_id"], name: "index_properties_on_agent_id"
    t.index ["kind"], name: "index_properties_on_kind"
    t.index ["status"], name: "index_properties_on_status"
  end

  create_table "sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "name", null: false
    t.string "phone", null: false
    t.string "role", default: "agent", null: false
    t.datetime "deactivated_at"
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "contacts", "users", column: "agent_id"
  add_foreign_key "enquiries", "contacts"
  add_foreign_key "enquiries", "properties"
  add_foreign_key "follow_ups", "contacts"
  add_foreign_key "follow_ups", "enquiries"
  add_foreign_key "interactions", "contacts"
  add_foreign_key "interactions", "enquiries"
  add_foreign_key "interactions", "users"
  add_foreign_key "listing_requests", "properties"
  add_foreign_key "listing_requests", "users", column: "assigned_agent_id"
  add_foreign_key "notification_deliveries", "notifications"
  add_foreign_key "notifications", "users", column: "recipient_id"
  add_foreign_key "properties", "active_storage_attachments", column: "cover_photo_id", on_delete: :nullify
  add_foreign_key "properties", "users", column: "agent_id"
  add_foreign_key "sessions", "users"
end
