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

ActiveRecord::Schema[8.1].define(version: 2026_12_22_210900) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "cohorts", force: :cascade do |t|
    t.bigint "organisation_id", null: false
    t.bigint "course_id", null: false
    t.bigint "coach_id"
    t.string "name", null: false
    t.date "starts_on", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["coach_id"], name: "index_cohorts_on_coach_id"
    t.index ["course_id"], name: "index_cohorts_on_course_id"
    t.index ["organisation_id"], name: "index_cohorts_on_organisation_id"
  end

  create_table "courses", force: :cascade do |t|
    t.bigint "organisation_id", null: false
    t.string "title", null: false
    t.string "slug", null: false
    t.text "summary"
    t.datetime "published_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["organisation_id", "slug"], name: "index_courses_on_organisation_id_and_slug", unique: true
    t.index ["organisation_id"], name: "index_courses_on_organisation_id"
  end

  create_table "enrolments", force: :cascade do |t|
    t.bigint "organisation_id", null: false
    t.bigint "user_id", null: false
    t.bigint "course_id", null: false
    t.bigint "cohort_id"
    t.datetime "started_at", null: false
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["cohort_id"], name: "index_enrolments_on_cohort_id"
    t.index ["course_id"], name: "index_enrolments_on_course_id"
    t.index ["organisation_id", "course_id"], name: "index_enrolments_on_organisation_id_and_course_id"
    t.index ["organisation_id"], name: "index_enrolments_on_organisation_id"
    t.index ["user_id", "course_id"], name: "index_enrolments_on_user_id_and_course_id", unique: true
    t.index ["user_id"], name: "index_enrolments_on_user_id"
  end

  create_table "lessons", force: :cascade do |t|
    t.bigint "unit_id", null: false
    t.string "title", null: false
    t.text "body"
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["unit_id", "position"], name: "index_lessons_on_unit_id_and_position"
    t.index ["unit_id"], name: "index_lessons_on_unit_id"
  end

  create_table "organisations", force: :cascade do |t|
    t.string "name", null: false
    t.string "slug", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["slug"], name: "index_organisations_on_slug", unique: true
  end

  create_table "retrieval_items", force: :cascade do |t|
    t.bigint "lesson_id", null: false
    t.text "prompt", null: false
    t.text "answer", null: false
    t.string "kind", default: "free_text", null: false
    t.jsonb "choices", default: [], null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["lesson_id", "position"], name: "index_retrieval_items_on_lesson_id_and_position"
    t.index ["lesson_id"], name: "index_retrieval_items_on_lesson_id"
  end

  create_table "review_attempts", force: :cascade do |t|
    t.bigint "organisation_id", null: false
    t.bigint "user_id", null: false
    t.bigint "retrieval_item_id", null: false
    t.boolean "correct", null: false
    t.integer "grade", null: false
    t.integer "interval_days_before", default: 0, null: false
    t.datetime "answered_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["organisation_id", "user_id", "answered_at"], name: "idx_on_organisation_id_user_id_answered_at_f66d1b51ad"
    t.index ["organisation_id"], name: "index_review_attempts_on_organisation_id"
    t.index ["retrieval_item_id", "answered_at"], name: "index_review_attempts_on_retrieval_item_id_and_answered_at"
    t.index ["retrieval_item_id"], name: "index_review_attempts_on_retrieval_item_id"
    t.index ["user_id"], name: "index_review_attempts_on_user_id"
  end

  create_table "review_schedules", force: :cascade do |t|
    t.bigint "organisation_id", null: false
    t.bigint "user_id", null: false
    t.bigint "retrieval_item_id", null: false
    t.date "next_due_on", null: false
    t.integer "interval_days", default: 0, null: false
    t.decimal "ease", precision: 4, scale: 2, default: "2.5", null: false
    t.integer "repetitions", default: 0, null: false
    t.integer "lapses", default: 0, null: false
    t.boolean "last_correct", default: false, null: false
    t.datetime "last_reviewed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["organisation_id", "user_id", "next_due_on"], name: "index_review_schedules_on_due_queue"
    t.index ["organisation_id"], name: "index_review_schedules_on_organisation_id"
    t.index ["retrieval_item_id"], name: "index_review_schedules_on_retrieval_item_id"
    t.index ["user_id", "retrieval_item_id"], name: "index_review_schedules_on_user_id_and_retrieval_item_id", unique: true
    t.index ["user_id"], name: "index_review_schedules_on_user_id"
  end

  create_table "units", force: :cascade do |t|
    t.bigint "course_id", null: false
    t.string "title", null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["course_id", "position"], name: "index_units_on_course_id_and_position"
    t.index ["course_id"], name: "index_units_on_course_id"
  end

  create_table "users", force: :cascade do |t|
    t.bigint "organisation_id", null: false
    t.string "name", null: false
    t.string "email", null: false
    t.string "password_digest", null: false
    t.string "role", default: "learner", null: false
    t.datetime "password_changed_at"
    t.datetime "deactivated_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["organisation_id", "email"], name: "index_users_on_organisation_id_and_email", unique: true
    t.index ["organisation_id"], name: "index_users_on_organisation_id"
  end

  add_foreign_key "cohorts", "courses"
  add_foreign_key "cohorts", "organisations"
  add_foreign_key "cohorts", "users", column: "coach_id"
  add_foreign_key "courses", "organisations"
  add_foreign_key "enrolments", "cohorts"
  add_foreign_key "enrolments", "courses"
  add_foreign_key "enrolments", "organisations"
  add_foreign_key "enrolments", "users"
  add_foreign_key "lessons", "units"
  add_foreign_key "retrieval_items", "lessons"
  add_foreign_key "review_attempts", "organisations"
  add_foreign_key "review_attempts", "retrieval_items"
  add_foreign_key "review_attempts", "users"
  add_foreign_key "review_schedules", "organisations"
  add_foreign_key "review_schedules", "retrieval_items"
  add_foreign_key "review_schedules", "users"
  add_foreign_key "units", "courses"
  add_foreign_key "users", "organisations"
end
