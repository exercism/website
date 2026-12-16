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

ActiveRecord::Schema[7.2].define(version: 2026_12_15_193007) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "citext"
  enable_extension "plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", limit: 255, null: false
    t.string "record_type", limit: 255, null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", precision: 0, null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", limit: 255, null: false
    t.string "filename", limit: 255, null: false
    t.string "content_type", limit: 255
    t.text "metadata"
    t.bigint "byte_size", null: false
    t.string "checksum", limit: 255
    t.datetime "created_at", precision: 0, null: false
    t.string "service_name", limit: 255, null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", limit: 255, null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "badges", force: :cascade do |t|
    t.string "type", limit: 255, null: false
    t.citext "name", null: false
    t.string "rarity", limit: 255, null: false
    t.string "icon", limit: 255, null: false
    t.string "description", limit: 255, null: false
    t.integer "num_awardees", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_badges_on_name", unique: true
    t.index ["type"], name: "index_badges_on_type", unique: true
  end

  create_table "blog_posts", force: :cascade do |t|
    t.string "uuid", limit: 255, null: false
    t.citext "slug", null: false
    t.string "category", limit: 255, null: false
    t.datetime "published_at", precision: 0, null: false
    t.string "title", limit: 255, null: false
    t.string "marketing_copy", limit: 280
    t.datetime "created_at", precision: 0, null: false
    t.datetime "updated_at", precision: 0, null: false
    t.string "image_url", limit: 255
    t.text "description"
    t.string "youtube_id", limit: 255
    t.bigint "author_id", null: false
    t.index ["author_id"], name: "fk_rails_b88cda424b"
    t.index ["published_at"], name: "index_blog_posts_on_published_at"
    t.index ["slug"], name: "index_blog_posts_on_slug", unique: true
  end

  create_table "bootcamp_concepts", force: :cascade do |t|
    t.citext "slug", null: false
    t.bigint "parent_id"
    t.integer "level_idx", null: false
    t.boolean "apex", default: false, null: false
    t.string "title", limit: 255, null: false
    t.text "description", null: false
    t.text "content_markdown", null: false
    t.text "content_html", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "uuid", limit: 255
    t.index ["parent_id"], name: "fk_rails_a7c513f5e1"
  end

  create_table "bootcamp_custom_functions", force: :cascade do |t|
    t.string "uuid", limit: 255, null: false
    t.bigint "user_id", null: false
    t.boolean "active", default: false, null: false
    t.text "code", null: false
    t.text "description", null: false
    t.text "tests", null: false
    t.citext "name", null: false
    t.integer "arity", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "depends_on", null: false
    t.boolean "predefined", default: false, null: false
    t.index ["user_id", "name"], name: "index_bootcamp_custom_functions_on_user_id_and_name", unique: true
    t.index ["user_id"], name: "index_bootcamp_custom_functions_on_user_id"
    t.index ["uuid"], name: "index_bootcamp_custom_functions_on_uuid", unique: true
  end

  create_table "bootcamp_drawings", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "uuid", limit: 255, null: false
    t.text "code", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "title", limit: 255, null: false
    t.string "background_slug", limit: 255, default: "none", null: false
    t.index ["user_id"], name: "index_bootcamp_drawings_on_user_id"
  end

  create_table "bootcamp_exercise_concepts", force: :cascade do |t|
    t.bigint "exercise_id", null: false
    t.bigint "concept_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["concept_id"], name: "index_bootcamp_exercise_concepts_on_concept_id"
    t.index ["exercise_id", "concept_id"], name: "index_bootcamp_exercise_concepts_on_exercise_id_and_concept_id", unique: true
  end

  create_table "bootcamp_exercises", force: :cascade do |t|
    t.bigint "project_id"
    t.citext "slug", null: false
    t.integer "idx", null: false
    t.string "title", limit: 255, null: false
    t.text "description", null: false
    t.integer "level_idx", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "has_bonus_tasks", default: false, null: false
    t.boolean "blocks_project_progression", default: true, null: false
    t.boolean "blocks_level_progression", default: true, null: false
    t.index ["level_idx"], name: "index_bootcamp_exercises_on_level_idx"
    t.index ["project_id", "slug"], name: "index_bootcamp_exercises_on_project_id_and_slug", unique: true
    t.index ["project_id"], name: "index_bootcamp_exercises_on_project_id"
  end

  create_table "bootcamp_levels", force: :cascade do |t|
    t.integer "idx", null: false
    t.string "title", limit: 255, null: false
    t.text "description", null: false
    t.text "content_markdown", null: false
    t.text "content_html", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "youtube_id", limit: 255
    t.string "labs_youtube_id", limit: 255
  end

  create_table "bootcamp_projects", force: :cascade do |t|
    t.citext "slug", null: false
    t.string "title", limit: 255, null: false
    t.text "description", null: false
    t.text "introduction_markdown", null: false
    t.text "introduction_html", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "bootcamp_settings", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "level_idx", default: 1, null: false
  end

  create_table "bootcamp_solutions", force: :cascade do |t|
    t.bigint "user_id"
    t.bigint "exercise_id"
    t.string "uuid", limit: 255, null: false
    t.text "code", null: false
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "passed_basic_tests", default: false
    t.boolean "passed_bonus_tests", default: false
    t.index ["exercise_id"], name: "index_bootcamp_solutions_on_exercise_id"
    t.index ["passed_basic_tests"], name: "index_bootcamp_solutions_on_passed_basic_tests"
    t.index ["passed_bonus_tests"], name: "index_bootcamp_solutions_on_passed_bonus_tests"
    t.index ["user_id", "exercise_id"], name: "index_bootcamp_solutions_on_user_id_and_exercise_id", unique: true
    t.index ["user_id"], name: "index_bootcamp_solutions_on_user_id"
  end

  create_table "bootcamp_submissions", force: :cascade do |t|
    t.string "uuid", limit: 255, null: false
    t.bigint "solution_id"
    t.integer "status", limit: 2, null: false
    t.text "code", null: false
    t.text "readonly_ranges", null: false
    t.text "test_results", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "custom_functions", null: false
    t.index ["solution_id"], name: "index_bootcamp_submissions_on_solution_id"
  end

  create_table "bootcamp_user_projects", force: :cascade do |t|
    t.bigint "user_id"
    t.bigint "project_id"
    t.integer "status", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["project_id"], name: "index_bootcamp_user_projects_on_project_id"
    t.index ["user_id", "project_id"], name: "index_bootcamp_user_projects_on_user_id_and_project_id", unique: true
    t.index ["user_id"], name: "index_bootcamp_user_projects_on_user_id"
  end

  create_table "community_stories", force: :cascade do |t|
    t.bigint "interviewer_id", null: false
    t.bigint "interviewee_id", null: false
    t.string "uuid", limit: 255, null: false
    t.citext "slug", null: false
    t.string "title", limit: 255, null: false
    t.string "blurb", limit: 280, null: false
    t.string "thumbnail_url", limit: 255, null: false
    t.string "image_url", limit: 255, null: false
    t.string "youtube_id", limit: 255, null: false
    t.integer "length_in_minutes", limit: 2, null: false
    t.datetime "published_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["interviewee_id"], name: "index_community_stories_on_interviewee_id"
    t.index ["interviewer_id"], name: "index_community_stories_on_interviewer_id"
    t.index ["uuid"], name: "index_community_stories_on_uuid", unique: true
  end

  create_table "community_videos", force: :cascade do |t|
    t.bigint "track_id"
    t.bigint "exercise_id"
    t.bigint "author_id"
    t.bigint "submitted_by_id", null: false
    t.integer "status", default: 0, null: false
    t.integer "platform", null: false
    t.string "title", limit: 255, null: false
    t.string "url", limit: 255, null: false
    t.string "watch_id", limit: 255, null: false
    t.string "embed_id", limit: 255, null: false
    t.string "channel_name", limit: 255, null: false
    t.string "thumbnail_url", limit: 255, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "channel_url", limit: 255, null: false
    t.string "embed_url", limit: 255, null: false
    t.datetime "published_at", precision: 0, default: -> { "statement_timestamp()" }, null: false
    t.index ["author_id"], name: "index_community_videos_on_author_id"
    t.index ["exercise_id"], name: "index_community_videos_on_exercise_id"
    t.index ["published_at"], name: "index_community_videos_on_published_at"
    t.index ["submitted_by_id"], name: "index_community_videos_on_submitted_by_id"
    t.index ["track_id"], name: "index_community_videos_on_track_id"
    t.index ["watch_id", "exercise_id"], name: "index_community_videos_on_watch_id_and_exercise_id", unique: true
  end

  create_table "conversation_messages", force: :cascade do |t|
    t.bigint "conversation_id", null: false
    t.bigint "user_id", null: false
    t.text "content_markdown", null: false
    t.text "content_html", null: false
    t.datetime "edited_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "discourse_post_id"
    t.index ["conversation_id", "id"], name: "index_conversation_messages_on_conversation_id_and_id"
    t.index ["discourse_post_id"], name: "index_conversation_messages_on_discourse_post_id", unique: true
    t.index ["user_id"], name: "index_conversation_messages_on_user_id"
  end

  create_table "conversation_participants", force: :cascade do |t|
    t.bigint "conversation_id", null: false
    t.bigint "user_id", null: false
    t.bigint "last_read_message_id", default: 0, null: false
    t.boolean "muted", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["conversation_id", "user_id"], name: "index_conversation_participants_on_conversation_id_and_user_id", unique: true
    t.index ["user_id"], name: "index_conversation_participants_on_user_id"
  end

  create_table "conversations", force: :cascade do |t|
    t.string "participants_key", null: false
    t.datetime "last_message_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["last_message_at"], name: "index_conversations_on_last_message_at"
    t.index ["participants_key"], name: "index_conversations_on_participants_key", unique: true
  end

  create_table "course_enrollments", force: :cascade do |t|
    t.bigint "user_id"
    t.string "name", limit: 255, null: false
    t.citext "email", null: false
    t.string "course_slug", limit: 255, null: false
    t.string "country_code_2", limit: 255
    t.datetime "paid_at"
    t.string "checkout_session_id", limit: 255
    t.citext "access_code"
    t.integer "email_status", limit: 2, default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "uuid", limit: 255, null: false
    t.index ["uuid"], name: "index_course_enrollments_on_uuid", unique: true
  end

  create_table "documents", force: :cascade do |t|
    t.string "uuid", limit: 255, null: false
    t.bigint "track_id"
    t.string "section", limit: 255, null: false
    t.citext "slug", null: false
    t.string "git_repo", limit: 255, null: false
    t.string "git_path", limit: 255, null: false
    t.string "title", limit: 255, null: false
    t.string "nav_title", limit: 255
    t.string "blurb", limit: 255
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "position", limit: 2, default: 0, null: false
    t.index ["section", "position"], name: "index_documents_on_section_and_position"
    t.index ["slug"], name: "index_documents_on_slug"
    t.index ["track_id", "position"], name: "index_documents_on_track_id_and_position"
    t.index ["track_id"], name: "index_documents_on_track_id"
    t.index ["uuid"], name: "index_documents_on_uuid", unique: true
  end

  create_table "donations_payments", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "subscription_id"
    t.decimal "amount_in_cents", precision: 10, scale: 2, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "email_status", limit: 2, default: 0, null: false
    t.integer "provider", limit: 2, default: 0, null: false
    t.string "external_id", limit: 255, null: false
    t.string "external_receipt_url", limit: 255
    t.integer "product", limit: 2, default: 0
    t.index ["external_id", "provider"], name: "index_donations_payments_on_external_id_and_provider", unique: true
    t.index ["subscription_id"], name: "index_donations_payments_on_subscription_id"
    t.index ["user_id"], name: "index_donations_payments_on_user_id"
  end

  create_table "donations_subscriptions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.decimal "amount_in_cents", precision: 10, scale: 2, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "email_status", limit: 2, default: 0, null: false
    t.integer "status", limit: 2, default: 0, null: false
    t.integer "provider", limit: 2, default: 0, null: false
    t.string "external_id", limit: 255, null: false
    t.integer "product", limit: 2, default: 0
    t.integer "interval", limit: 2, default: 0, null: false
    t.index ["external_id", "provider"], name: "index_donations_subscriptions_on_external_id_and_provider", unique: true
    t.index ["user_id"], name: "index_donations_subscriptions_on_user_id"
  end

  create_table "exercise_approach_authorships", force: :cascade do |t|
    t.bigint "exercise_approach_id", null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["exercise_approach_id", "user_id"], name: "index_exercise_approach_author_approach_id_user_id", unique: true
    t.index ["exercise_approach_id"], name: "index_exercise_approaches_authorships_on_approach_id"
    t.index ["user_id"], name: "index_exercise_approach_authorships_on_user_id"
  end

  create_table "exercise_approach_contributorships", force: :cascade do |t|
    t.bigint "exercise_approach_id", null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["exercise_approach_id", "user_id"], name: "index_exercise_approach_contributor_approach_id_user_id", unique: true
    t.index ["exercise_approach_id"], name: "index_exercise_approaches_contributorships_on_approach_id"
    t.index ["user_id"], name: "index_exercise_approach_contributorships_on_user_id"
  end

  create_table "exercise_approach_introduction_authorships", force: :cascade do |t|
    t.bigint "exercise_id", null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["exercise_id", "user_id"], name: "index_exercise_approach_intro_authors_on_exercise_and_user", unique: true
    t.index ["exercise_id"], name: "index_exercise_approach_introduction_authorships_on_exercise_id"
    t.index ["user_id"], name: "index_exercise_approach_introduction_authorships_on_user_id"
  end

  create_table "exercise_approach_introduction_contributorships", force: :cascade do |t|
    t.bigint "exercise_id", null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["exercise_id", "user_id"], name: "index_exercise_approach_intro_contris_on_exercise_and_user", unique: true
    t.index ["exercise_id"], name: "index_exercise_approach_intro_contributorships_on_exercise_id"
    t.index ["user_id"], name: "index_exercise_approach_intro_contributorships_on_user_id"
  end

  create_table "exercise_approaches", force: :cascade do |t|
    t.bigint "exercise_id", null: false
    t.string "uuid", limit: 255, null: false
    t.citext "slug", null: false
    t.string "title", limit: 255, null: false
    t.string "blurb", limit: 350, null: false
    t.string "synced_to_git_sha", limit: 255, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.json "tags"
    t.integer "num_solutions", default: 0, null: false
    t.integer "position", limit: 2, null: false
    t.index ["exercise_id", "position"], name: "index_exercise_approaches_on_exercise_id_and_position"
    t.index ["exercise_id", "uuid"], name: "index_exercise_approaches_on_exercise_id_and_uuid", unique: true
    t.index ["exercise_id"], name: "index_exercise_approaches_on_exercise_id"
    t.index ["uuid"], name: "index_exercise_approaches_on_uuid"
  end

  create_table "exercise_article_authorships", force: :cascade do |t|
    t.bigint "exercise_article_id", null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["exercise_article_id", "user_id"], name: "index_exercise_article_author_article_id_user_id", unique: true
    t.index ["exercise_article_id"], name: "index_exercise_article_authorships_on_article_id"
    t.index ["user_id"], name: "index_exercise_article_authorships_on_user_id"
  end

  create_table "exercise_article_contributorships", force: :cascade do |t|
    t.bigint "exercise_article_id", null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["exercise_article_id", "user_id"], name: "index_exercise_article_contributor_article_id_user_id", unique: true
    t.index ["exercise_article_id"], name: "index_exercise_article_contributorships_on_article_id"
    t.index ["user_id"], name: "index_exercise_article_contributorships_on_user_id"
  end

  create_table "exercise_articles", force: :cascade do |t|
    t.bigint "exercise_id", null: false
    t.string "uuid", limit: 255, null: false
    t.citext "slug", null: false
    t.string "title", limit: 255, null: false
    t.string "blurb", limit: 350, null: false
    t.string "synced_to_git_sha", limit: 255, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "position", limit: 2, null: false
    t.index ["exercise_id", "position"], name: "index_exercise_articles_on_exercise_id_and_position"
    t.index ["exercise_id", "uuid"], name: "index_exercise_articles_on_exercise_id_and_uuid", unique: true
    t.index ["exercise_id"], name: "index_exercise_articles_on_exercise_id"
    t.index ["uuid"], name: "index_exercise_articles_on_uuid"
  end

  create_table "exercise_authorships", force: :cascade do |t|
    t.bigint "exercise_id", null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["exercise_id", "user_id"], name: "index_exercise_authorships_on_exercise_id_and_user_id", unique: true
    t.index ["exercise_id"], name: "index_exercise_authorships_on_exercise_id"
    t.index ["user_id"], name: "index_exercise_authorships_on_user_id"
  end

  create_table "exercise_contributorships", force: :cascade do |t|
    t.bigint "exercise_id", null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["exercise_id", "user_id"], name: "index_exercise_contributorships_on_exercise_id_and_user_id", unique: true
    t.index ["exercise_id"], name: "index_exercise_contributorships_on_exercise_id"
    t.index ["user_id"], name: "index_exercise_contributorships_on_user_id"
  end

  create_table "exercise_practiced_concepts", force: :cascade do |t|
    t.bigint "exercise_id", null: false
    t.bigint "track_concept_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["exercise_id", "track_concept_id"], name: "index_exercise_practiced_concepts_uniq", unique: true
    t.index ["exercise_id"], name: "index_exercise_practiced_concepts_on_exercise_id"
    t.index ["track_concept_id"], name: "index_exercise_practiced_concepts_on_track_concept_id"
  end

  create_table "exercise_prerequisites", force: :cascade do |t|
    t.bigint "exercise_id", null: false
    t.bigint "track_concept_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["exercise_id", "track_concept_id"], name: "index_exercise_prerequisites_uniq", unique: true
    t.index ["exercise_id"], name: "index_exercise_prerequisites_on_exercise_id"
    t.index ["track_concept_id"], name: "index_exercise_prerequisites_on_track_concept_id"
  end

  create_table "exercise_representations", force: :cascade do |t|
    t.bigint "exercise_id", null: false
    t.bigint "source_submission_id", null: false
    t.text "ast", null: false
    t.string "ast_digest", limit: 255, null: false
    t.text "mapping"
    t.integer "feedback_type", limit: 2
    t.text "feedback_markdown"
    t.text "feedback_html"
    t.bigint "feedback_author_id"
    t.bigint "feedback_editor_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "num_submissions", default: 1, null: false
    t.datetime "last_submitted_at", default: -> { "statement_timestamp()" }, null: false
    t.bigint "track_id"
    t.string "uuid", limit: 255
    t.datetime "feedback_added_at"
    t.integer "representer_version", limit: 2, default: 1, null: false
    t.integer "exercise_version", limit: 2, default: 1, null: false
    t.integer "draft_feedback_type", limit: 2
    t.text "draft_feedback_markdown"
    t.string "exercise_id_and_ast_digest_idx_cache", limit: 255
    t.integer "num_published_solutions", default: 0, null: false
    t.bigint "oldest_solution_id"
    t.bigint "prestigious_solution_id"
    t.integer "prestigious_solution_num_loc"
    t.integer "prestigious_solution_author_track_reputation"
    t.index ["ast_digest"], name: "index_exercise_representations_on_ast_digest"
    t.index ["exercise_id", "ast_digest", "representer_version", "exercise_version"], name: "exercise_representations_guard", unique: true
    t.index ["exercise_id", "num_published_solutions", "id"], name: "index_exercise_representations_published_popular", order: { num_published_solutions: :desc }, where: "(num_published_solutions > 0)"
    t.index ["exercise_id", "prestigious_solution_author_track_reputation", "id"], name: "index_exercise_representations_published_reputation", order: { prestigious_solution_author_track_reputation: "DESC NULLS LAST" }, where: "(num_published_solutions > 0)"
    t.index ["exercise_id", "prestigious_solution_id"], name: "index_exercise_representations_published_prestigious", where: "(num_published_solutions > 0)"
    t.index ["exercise_id", "prestigious_solution_num_loc", "id"], name: "index_exercise_representations_published_fewest_loc", where: "(num_published_solutions > 0)"
    t.index ["exercise_id", "representer_version", "num_submissions"], name: "index_exercise_representations_queue_by_exercise", order: { num_submissions: :desc }, where: "((feedback_type IS NULL) AND (num_submissions > 1))"
    t.index ["exercise_id_and_ast_digest_idx_cache", "id"], name: "index_sub_rep"
    t.index ["feedback_author_id"], name: "index_exercise_representations_feedback_author", where: "(feedback_author_id IS NOT NULL)"
    t.index ["feedback_editor_id"], name: "index_exercise_representations_feedback_editor", where: "(feedback_editor_id IS NOT NULL)"
    t.index ["oldest_solution_id"], name: "exercise_representations_oldest_solution_id"
    t.index ["source_submission_id"], name: "index_exercise_representations_on_source_submission_id"
    t.index ["track_id", "representer_version", "last_submitted_at"], name: "index_exercise_representations_queue_by_recent", order: { last_submitted_at: :desc }, where: "((feedback_type IS NULL) AND (num_submissions > 1))"
    t.index ["track_id", "representer_version", "num_submissions"], name: "index_exercise_representations_queue_by_submissions", order: { num_submissions: :desc }, where: "((feedback_type IS NULL) AND (num_submissions > 1))"
    t.index ["track_id", "representer_version"], name: "index_exercise_representations_track_version_desc", order: { representer_version: :desc }
    t.index ["track_id", "representer_version"], name: "index_exercise_representations_with_feedback", where: "(feedback_type IS NOT NULL)"
    t.index ["track_id"], name: "index_exercise_representations_on_track_id"
    t.index ["uuid"], name: "index_exercise_representations_on_uuid", unique: true
  end

  create_table "exercise_tags", force: :cascade do |t|
    t.citext "tag", null: false
    t.boolean "filterable", default: true, null: false
    t.bigint "exercise_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["exercise_id", "tag"], name: "index_exercise_tags_on_exercise_id_and_tag", unique: true
    t.index ["exercise_id"], name: "index_exercise_tags_on_exercise_id"
  end

  create_table "exercise_taught_concepts", force: :cascade do |t|
    t.bigint "exercise_id", null: false
    t.bigint "track_concept_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["exercise_id", "track_concept_id"], name: "index_exercise_taught_concepts_uniq", unique: true
    t.index ["exercise_id"], name: "index_exercise_taught_concepts_on_exercise_id"
    t.index ["track_concept_id"], name: "index_exercise_taught_concepts_on_track_concept_id"
  end

  create_table "exercises", force: :cascade do |t|
    t.bigint "track_id", null: false
    t.string "uuid", limit: 255, null: false
    t.citext "slug", null: false
    t.string "title", limit: 255, null: false
    t.text "blurb"
    t.integer "difficulty", default: 1, null: false
    t.integer "position"
    t.datetime "created_at", precision: 0, null: false
    t.datetime "updated_at", precision: 0, null: false
    t.integer "median_wait_time"
    t.integer "status", limit: 2, default: 2, null: false
    t.string "icon_name", limit: 255, null: false
    t.string "type", limit: 255, null: false
    t.string "git_sha", limit: 255, null: false
    t.string "synced_to_git_sha", limit: 255, null: false
    t.string "git_important_files_hash", limit: 255, null: false
    t.boolean "has_test_runner", default: false, null: false
    t.integer "num_published_solutions", default: 0, null: false
    t.boolean "has_approaches", default: false, null: false
    t.integer "representer_version", limit: 2, default: 1, null: false
    t.index ["track_id", "slug"], name: "index_exercises_on_track_id_and_slug"
    t.index ["track_id", "uuid"], name: "index_exercises_on_track_id_and_uuid", unique: true
    t.index ["track_id"], name: "fk_rails_a796d89c21"
  end

  create_table "forum_category_watches", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "category", null: false
    t.bigint "track_id"
    t.bigint "exercise_id"
    t.string "locale"
    t.boolean "general", default: false, null: false
    t.index ["category"], name: "index_forum_category_watches_on_category"
    t.index ["user_id", "category", "track_id", "exercise_id", "locale", "general"], name: "index_forum_category_watches_on_user_id_and_list", unique: true, nulls_not_distinct: true
    t.index ["user_id"], name: "index_forum_category_watches_on_user_id"
  end

  create_table "forum_drafts", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "key", null: false
    t.string "title"
    t.text "content_markdown"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "track_slug"
    t.string "exercise_slug"
    t.string "category"
    t.string "locale"
    t.index ["user_id", "key"], name: "index_forum_drafts_on_user_id_and_key", unique: true
  end

  create_table "forum_likes", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "post_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["post_id"], name: "index_forum_likes_on_post_id"
    t.index ["user_id", "post_id"], name: "index_forum_likes_on_user_id_and_post_id", unique: true
  end

  create_table "forum_post_revisions", force: :cascade do |t|
    t.bigint "post_id", null: false
    t.bigint "user_id", null: false
    t.integer "number", null: false
    t.text "content_markdown", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["post_id", "number"], name: "index_forum_post_revisions_on_post_id_and_number", unique: true
    t.index ["post_id"], name: "index_forum_post_revisions_on_post_id"
    t.index ["user_id"], name: "index_forum_post_revisions_on_user_id"
  end

  create_table "forum_posts", force: :cascade do |t|
    t.bigint "thread_id", null: false
    t.bigint "user_id", null: false
    t.integer "number", null: false
    t.bigint "reply_to_post_id"
    t.text "content_markdown", null: false
    t.text "content_html", null: false
    t.integer "likes_count", default: 0, null: false
    t.datetime "edited_at"
    t.integer "revisions_count", default: 0, null: false
    t.virtual "search_vector", type: :tsvector, as: "to_tsvector('english'::regconfig, content_markdown)", stored: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "deleted_at"
    t.integer "moderation_status", limit: 2, default: 1, null: false
    t.bigint "discourse_id"
    t.index "to_tsvector('simple'::regconfig, content_markdown)", name: "index_forum_posts_on_simple_content_markdown", using: :gin
    t.index ["discourse_id"], name: "index_forum_posts_on_discourse_id", unique: true
    t.index ["moderation_status", "thread_id"], name: "index_forum_posts_opening_on_moderation_status", where: "(number = 1)"
    t.index ["reply_to_post_id"], name: "index_forum_posts_on_reply_to_post_id"
    t.index ["search_vector"], name: "index_forum_posts_on_search_vector", using: :gin
    t.index ["thread_id", "number"], name: "index_forum_posts_on_thread_id_and_number", unique: true
    t.index ["thread_id", "number"], name: "index_forum_posts_on_thread_id_and_number_live", where: "(deleted_at IS NULL)"
    t.index ["thread_id"], name: "index_forum_posts_on_thread_id"
    t.index ["user_id"], name: "index_forum_posts_on_user_id"
  end

  create_table "forum_thread_anonymous_views", force: :cascade do |t|
    t.bigint "thread_id", null: false
    t.string "visitor_hash", limit: 64, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["thread_id", "visitor_hash"], name: "idx_on_thread_id_visitor_hash_f3f6788578", unique: true
  end

  create_table "forum_thread_readings", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "thread_id", null: false
    t.integer "last_read_post_number", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["thread_id", "user_id"], name: "index_forum_thread_readings_on_thread_id_and_user_id"
    t.index ["user_id", "thread_id"], name: "index_forum_thread_readings_on_user_id_and_thread_id", unique: true
  end

  create_table "forum_thread_reputation_checks", force: :cascade do |t|
    t.bigint "thread_id", null: false
    t.jsonb "answers", null: false
    t.datetime "created_at", null: false
    t.index ["thread_id"], name: "index_forum_thread_reputation_checks_on_thread_id"
  end

  create_table "forum_thread_watches", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "thread_id", null: false
    t.boolean "watching", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["thread_id"], name: "index_forum_thread_watches_on_thread_id"
    t.index ["user_id", "thread_id"], name: "index_forum_thread_watches_on_user_id_and_thread_id", unique: true
    t.index ["user_id"], name: "index_forum_thread_watches_on_user_id"
  end

  create_table "forum_threads", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "title", null: false
    t.string "slug", null: false
    t.integer "posts_count", default: 0, null: false
    t.integer "likes_count", default: 0, null: false
    t.integer "views_count", default: 0, null: false
    t.datetime "last_posted_at", null: false
    t.bigint "last_post_user_id"
    t.bigint "resolution_post_id"
    t.datetime "pinned_at"
    t.datetime "locked_at"
    t.virtual "search_vector", type: :tsvector, as: "to_tsvector('english'::regconfig, (title)::text)", stored: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "track_id"
    t.bigint "exercise_id"
    t.string "category", null: false
    t.bigint "resolution_marked_by_id"
    t.bigint "participant_ids", default: [], null: false, array: true
    t.bigint "discourse_id"
    t.datetime "discourse_updated_at"
    t.boolean "reputation_awarded", default: false, null: false
    t.integer "last_post_number", default: 0, null: false
    t.datetime "reputation_queued_at"
    t.integer "watchers_count", default: 0, null: false
    t.boolean "visible", default: true, null: false
    t.integer "last_visible_post_number", default: 0, null: false
    t.string "locale"
    t.text "title_html"
    t.datetime "last_activity_at"
    t.datetime "agent_pending_since"
    t.index "to_tsvector('simple'::regconfig, (title)::text)", name: "index_forum_threads_on_simple_title", using: :gin
    t.index ["agent_pending_since"], name: "index_forum_threads_on_agent_pending_since", where: "(agent_pending_since IS NOT NULL)"
    t.index ["category", "last_posted_at"], name: "index_forum_threads_on_category_and_last_posted_at"
    t.index ["discourse_id"], name: "index_forum_threads_on_discourse_id", unique: true
    t.index ["exercise_id"], name: "index_forum_threads_on_exercise_id"
    t.index ["last_post_user_id"], name: "index_forum_threads_on_last_post_user_id"
    t.index ["last_posted_at"], name: "index_forum_threads_awaiting_reputation", where: "(reputation_awarded = false)"
    t.index ["last_posted_at"], name: "index_forum_threads_on_last_posted_at"
    t.index ["likes_count", "posts_count"], name: "index_forum_threads_on_likes_count_and_posts_count"
    t.index ["resolution_marked_by_id"], name: "index_forum_threads_on_resolution_marked_by_id"
    t.index ["resolution_post_id"], name: "index_forum_threads_on_resolution_post_id"
    t.index ["search_vector"], name: "index_forum_threads_on_search_vector", using: :gin
    t.index ["track_id"], name: "index_forum_threads_on_track_id"
    t.index ["user_id"], name: "index_forum_threads_on_user_id"
  end

  create_table "friendly_id_slugs", force: :cascade do |t|
    t.citext "slug", null: false
    t.integer "sluggable_id", null: false
    t.string "sluggable_type", limit: 50
    t.string "scope", limit: 190
    t.datetime "created_at", precision: 0
    t.index ["slug", "sluggable_type", "scope"], name: "index_friendly_id_slugs_on_slug_and_sluggable_type_and_scope", unique: true
    t.index ["slug", "sluggable_type"], name: "index_friendly_id_slugs_on_slug_and_sluggable_type"
    t.index ["sluggable_id"], name: "index_friendly_id_slugs_on_sluggable_id"
    t.index ["sluggable_type"], name: "index_friendly_id_slugs_on_sluggable_type"
  end

  create_table "generic_exercises", force: :cascade do |t|
    t.citext "slug", null: false
    t.string "title", limit: 255, null: false
    t.string "blurb", limit: 255, null: false
    t.string "source", limit: 255
    t.string "source_url", limit: 255
    t.string "deep_dive_youtube_id", limit: 255
    t.integer "status", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "deep_dive_blurb", limit: 255
    t.index ["slug"], name: "index_generic_exercises_on_slug", unique: true
    t.index ["title"], name: "index_generic_exercises_on_title"
  end

  create_table "github_issue_labels", force: :cascade do |t|
    t.bigint "github_issue_id", null: false
    t.citext "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["github_issue_id", "name"], name: "index_github_issue_labels_on_github_issue_id_and_name", unique: true
    t.index ["github_issue_id"], name: "index_github_issue_labels_on_github_issue_id"
  end

  create_table "github_issues", force: :cascade do |t|
    t.string "node_id", limit: 255, null: false
    t.integer "number", null: false
    t.string "title", limit: 255, null: false
    t.integer "status", limit: 2, default: 0, null: false
    t.string "repo", limit: 255, null: false
    t.citext "opened_by_username"
    t.datetime "opened_at", precision: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "last_activity_at"
    t.datetime "agent_pending_since"
    t.boolean "private_repo", default: false, null: false
    t.index ["agent_pending_since"], name: "index_github_issues_on_agent_pending_since", where: "(agent_pending_since IS NOT NULL)"
    t.index ["node_id"], name: "index_github_issues_on_node_id", unique: true
    t.index ["repo", "number"], name: "index_github_issues_on_repo_and_number"
  end

  create_table "github_organization_members", force: :cascade do |t|
    t.citext "username", null: false
    t.boolean "alumnus", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["username"], name: "index_github_organization_members_on_username", unique: true
  end

  create_table "github_pull_request_reviews", force: :cascade do |t|
    t.bigint "github_pull_request_id", null: false
    t.string "node_id", limit: 255, null: false
    t.citext "reviewer_username"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["github_pull_request_id"], name: "index_github_pull_request_reviews_on_github_pull_request_id"
    t.index ["node_id"], name: "index_github_pull_request_reviews_on_node_id", unique: true
    t.index ["reviewer_username"], name: "index_github_pull_request_reviews_on_reviewer_username"
  end

  create_table "github_pull_requests", force: :cascade do |t|
    t.string "node_id", limit: 255, null: false
    t.integer "number", null: false
    t.string "repo", limit: 255, null: false
    t.citext "author_username"
    t.citext "merged_by_username"
    t.string "title", limit: 255
    t.text "data", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "state", limit: 2, default: 1, null: false
    t.datetime "last_activity_at"
    t.datetime "agent_pending_since"
    t.boolean "private_repo", default: false, null: false
    t.index ["agent_pending_since"], name: "index_github_pull_requests_on_agent_pending_since", where: "(agent_pending_since IS NOT NULL)"
    t.index ["author_username", "state"], name: "index_github_pull_requests_on_author_username_and_state"
    t.index ["merged_by_username", "state"], name: "index_github_pull_requests_on_merged_by_username_and_state"
    t.index ["node_id"], name: "index_github_pull_requests_on_node_id", unique: true
    t.index ["repo", "number"], name: "index_github_pull_requests_on_repo_and_number"
  end

  create_table "github_team_members", force: :cascade do |t|
    t.citext "team_name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.bigint "track_id"
    t.index ["track_id"], name: "index_github_team_members_on_track_id"
    t.index ["user_id", "team_name"], name: "index_github_team_members_on_user_id_and_team_name", unique: true
    t.index ["user_id", "track_id"], name: "index_github_team_members_on_user_id_and_track_id", unique: true
    t.index ["user_id"], name: "index_github_team_members_on_user_id"
  end

  create_table "iterations", force: :cascade do |t|
    t.bigint "solution_id", null: false
    t.datetime "created_at", precision: 0, null: false
    t.datetime "updated_at", precision: 0, null: false
    t.string "solution_type", limit: 255, default: "Solution", null: false
    t.string "legacy_uuid", limit: 255
    t.bigint "submission_id", null: false
    t.string "uuid", limit: 255, null: false
    t.datetime "deleted_at", precision: 0
    t.integer "idx", limit: 2, null: false
    t.string "snippet", limit: 1500
    t.integer "num_loc"
    t.integer "snippet_version", limit: 2
    t.index ["created_at", "solution_id"], name: "index_iterations_on_created_at_and_solution_id"
    t.index ["solution_id"], name: "fk_rails_5d9f1bf4bd"
    t.index ["submission_id"], name: "index_iterations_on_submission_id", unique: true
    t.index ["uuid"], name: "iterations_uuid"
  end

  create_table "link_titles", force: :cascade do |t|
    t.text "url", null: false
    t.string "title"
    t.datetime "fetched_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["url"], name: "index_link_titles_on_url", unique: true
  end

  create_table "mailshots", force: :cascade do |t|
    t.citext "slug", null: false
    t.string "email_communication_preferences_key", limit: 255, null: false
    t.boolean "test_sent", default: false, null: false
    t.json "sent_to_audiences"
    t.string "subject", limit: 255, null: false
    t.string "button_url", limit: 255, null: false
    t.string "button_text", limit: 255, null: false
    t.text "text_content", null: false
    t.text "content_markdown", null: false
    t.text "content_html", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["slug"], name: "index_mailshots_on_slug", unique: true
  end

  create_table "mentor_discussion_posts", force: :cascade do |t|
    t.string "uuid", limit: 255, null: false
    t.bigint "discussion_id", null: false
    t.bigint "iteration_id", null: false
    t.bigint "user_id", null: false
    t.text "content_markdown", null: false
    t.text "content_html", null: false
    t.boolean "seen_by_student", default: false, null: false
    t.boolean "seen_by_mentor", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "moderation_status", limit: 2, default: 1, null: false
    t.index ["discussion_id"], name: "index_mentor_discussion_posts_on_discussion_id"
    t.index ["iteration_id"], name: "index_mentor_discussion_posts_on_iteration_id"
    t.index ["user_id"], name: "index_mentor_discussion_posts_on_user_id"
    t.index ["uuid"], name: "index_mentor_discussion_posts_on_uuid", unique: true
  end

  create_table "mentor_discussions", force: :cascade do |t|
    t.bigint "mentor_id", null: false
    t.bigint "solution_id", null: false
    t.integer "rating"
    t.datetime "created_at", precision: 0, null: false
    t.datetime "updated_at", precision: 0, null: false
    t.datetime "awaiting_mentor_since", precision: 0
    t.datetime "mentor_reminder_sent_at", precision: 0
    t.string "uuid", limit: 255, null: false
    t.integer "num_posts", default: 0, null: false
    t.boolean "anonymous_mode", default: false, null: false
    t.datetime "awaiting_student_since", precision: 0
    t.bigint "request_id", null: false
    t.integer "status", limit: 2, default: 0, null: false
    t.datetime "finished_at", precision: 0
    t.integer "finished_by", limit: 2
    t.boolean "external", default: false, null: false
    t.bigint "student_id", null: false
    t.bigint "track_id", null: false
    t.index ["mentor_id", "status"], name: "index_mentor_discussions_on_mentor_id_status_student_track", include: ["student_id", "track_id"]
    t.index ["mentor_id", "updated_at", "id"], name: "index_mentor_discussions_on_mentor_id_and_updated_at", order: { updated_at: :desc, id: :desc }
    t.index ["request_id"], name: "fk_rails_38162d0a13"
    t.index ["solution_id"], name: "fk_rails_704ccdde73"
    t.index ["status", "awaiting_mentor_since"], name: "index_mentor_discussions_on_status_and_awaiting_mentor_since"
    t.index ["status", "awaiting_student_since"], name: "index_mentor_discussions_on_status_and_awaiting_student_since"
    t.index ["uuid"], name: "index_mentor_discussions_on_uuid", unique: true
  end

  create_table "mentor_request_locks", force: :cascade do |t|
    t.bigint "request_id", null: false
    t.bigint "locked_by_id", null: false
    t.datetime "locked_until", precision: 0, null: false
    t.index ["request_id", "locked_by_id"], name: "index_mentor_request_locks_on_request_id_and_locked_by_id"
    t.index ["request_id"], name: "index_mentor_request_locks_on_request_id"
  end

  create_table "mentor_requests", force: :cascade do |t|
    t.string "uuid", limit: 255, null: false
    t.bigint "solution_id", null: false
    t.bigint "track_id", null: false
    t.bigint "exercise_id", null: false
    t.bigint "student_id", null: false
    t.integer "status", limit: 2, default: 0, null: false
    t.text "comment_markdown", null: false
    t.text "comment_html", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "external", default: false, null: false
    t.integer "moderation_status", limit: 2, default: 1, null: false
    t.index ["exercise_id", "status"], name: "index_mentor_requests_on_exercise_id_and_status"
    t.index ["exercise_id"], name: "index_mentor_requests_on_exercise_id"
    t.index ["solution_id"], name: "index_mentor_requests_on_solution_id"
    t.index ["status", "exercise_id"], name: "index_mentor_requests_on_status_and_exercise_id"
    t.index ["status", "track_id"], name: "index_mentor_requests_on_status_and_track_id"
    t.index ["student_id"], name: "index_mentor_requests_on_student_id"
    t.index ["track_id", "exercise_id"], name: "index_mentor_requests_on_track_id_and_exercise_id"
    t.index ["track_id", "status"], name: "index_mentor_requests_on_track_id_and_status"
    t.index ["track_id"], name: "index_mentor_requests_on_track_id"
    t.index ["uuid"], name: "index_mentor_requests_on_uuid", unique: true
  end

  create_table "mentor_student_relationships", force: :cascade do |t|
    t.bigint "mentor_id", null: false
    t.bigint "student_id", null: false
    t.boolean "favorited", default: false, null: false
    t.boolean "blocked_by_mentor", default: false, null: false
    t.boolean "blocked_by_student", default: false, null: false
    t.integer "num_discussions", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["mentor_id", "student_id"], name: "index_mentor_student_relationships_on_mentor_id_and_student_id", unique: true
    t.index ["mentor_id"], name: "index_mentor_student_relationships_on_mentor_id"
    t.index ["student_id"], name: "index_mentor_student_relationships_on_student_id"
  end

  create_table "mentor_testimonials", force: :cascade do |t|
    t.bigint "mentor_id", null: false
    t.bigint "student_id", null: false
    t.bigint "discussion_id", null: false
    t.string "uuid", limit: 255, null: false
    t.text "content", null: false
    t.boolean "revealed", default: false, null: false
    t.boolean "published", default: true, null: false
    t.datetime "deleted_at", precision: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["discussion_id"], name: "index_mentor_testimonials_on_discussion_id", unique: true
    t.index ["mentor_id", "discussion_id"], name: "index_on_mentor_testimonials_track_lookup"
    t.index ["mentor_id", "revealed"], name: "index_mentor_testimonials_on_mentor_id_and_revealed"
    t.index ["student_id"], name: "index_mentor_testimonials_on_student_id"
    t.index ["uuid"], name: "index_mentor_testimonials_on_uuid"
  end

  create_table "metrics", force: :cascade do |t|
    t.string "type", limit: 255, null: false
    t.text "params", null: false
    t.bigint "track_id"
    t.bigint "user_id"
    t.string "uniqueness_key", limit: 255, null: false
    t.datetime "occurred_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "country_code", limit: 2
    t.string "coordinates", limit: 255
    t.string "country_name", limit: 255
    t.index ["track_id"], name: "index_metrics_on_track_id"
    t.index ["type", "track_id", "occurred_at"], name: "index_metrics_on_type_and_track_id_and_occurred_at"
    t.index ["uniqueness_key"], name: "index_metrics_on_uniqueness_key", unique: true
  end

  create_table "moderation_actions", force: :cascade do |t|
    t.bigint "actor_id", null: false
    t.bigint "user_id", null: false
    t.string "subject_type"
    t.bigint "subject_id"
    t.string "action", null: false
    t.text "reason"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["actor_id"], name: "index_moderation_actions_on_actor_id"
    t.index ["subject_type", "subject_id"], name: "index_moderation_actions_on_subject"
    t.index ["user_id"], name: "index_moderation_actions_on_user_id"
  end

  create_table "moderation_checks", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "record_type"
    t.bigint "record_id"
    t.integer "result_status", limit: 2, null: false
    t.jsonb "scores", null: false
    t.string "flagged_question"
    t.datetime "created_at", null: false
    t.index ["record_type", "record_id"], name: "index_moderation_checks_on_record"
    t.index ["user_id"], name: "index_moderation_checks_on_user_id"
  end

  create_table "moderation_items", force: :cascade do |t|
    t.string "subject_type", null: false
    t.bigint "subject_id", null: false
    t.string "record_type"
    t.bigint "record_id"
    t.bigint "user_id", null: false
    t.bigint "reporter_id"
    t.bigint "resolved_by_id"
    t.integer "source", limit: 2, null: false
    t.integer "state", limit: 2, default: 0, null: false
    t.string "resolution"
    t.string "flagged_question"
    t.decimal "score", precision: 5, scale: 4
    t.text "reason"
    t.text "content_snapshot"
    t.string "context"
    t.datetime "resolved_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["reporter_id", "source", "created_at"], name: "index_moderation_items_on_reporter_source_created"
    t.index ["reporter_id"], name: "index_moderation_items_on_reporter_id"
    t.index ["resolved_by_id"], name: "index_moderation_items_on_resolved_by_id"
    t.index ["state", "id"], name: "index_moderation_items_on_state_and_id"
    t.index ["subject_type", "subject_id"], name: "index_moderation_items_on_subject"
    t.index ["user_id"], name: "index_moderation_items_on_user_id"
  end

  create_table "oauth_access_grants", force: :cascade do |t|
    t.bigint "resource_owner_id", null: false
    t.bigint "application_id", null: false
    t.string "token", limit: 255, null: false
    t.integer "expires_in", null: false
    t.text "redirect_uri", null: false
    t.string "scopes", limit: 255, default: "", null: false
    t.datetime "created_at", null: false
    t.datetime "revoked_at"
    t.string "code_challenge", limit: 255
    t.string "code_challenge_method", limit: 255
    t.index ["application_id"], name: "index_oauth_access_grants_on_application_id"
    t.index ["resource_owner_id"], name: "index_oauth_access_grants_on_resource_owner_id"
    t.index ["token"], name: "index_oauth_access_grants_on_token", unique: true
  end

  create_table "oauth_access_tokens", force: :cascade do |t|
    t.bigint "resource_owner_id"
    t.bigint "application_id", null: false
    t.string "token", limit: 255, null: false
    t.string "refresh_token", limit: 255
    t.integer "expires_in"
    t.string "scopes", limit: 255
    t.datetime "created_at", null: false
    t.datetime "revoked_at"
    t.string "previous_refresh_token", limit: 255, default: "", null: false
    t.index ["application_id"], name: "index_oauth_access_tokens_on_application_id"
    t.index ["refresh_token"], name: "index_oauth_access_tokens_on_refresh_token", unique: true
    t.index ["resource_owner_id"], name: "index_oauth_access_tokens_on_resource_owner_id"
    t.index ["token"], name: "index_oauth_access_tokens_on_token", unique: true
  end

  create_table "oauth_applications", force: :cascade do |t|
    t.string "name", limit: 255, null: false
    t.string "uid", limit: 255, null: false
    t.string "secret", limit: 255, null: false
    t.text "redirect_uri", null: false
    t.string "scopes", limit: 255, default: "", null: false
    t.boolean "confidential", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["uid"], name: "index_oauth_applications_on_uid", unique: true
  end

  create_table "partner_adverts", force: :cascade do |t|
    t.string "uuid", limit: 255, null: false
    t.bigint "partner_id"
    t.integer "status", default: 0, null: false
    t.integer "num_impressions", default: 0, null: false
    t.integer "num_clicks", default: 0, null: false
    t.string "url", limit: 255, null: false
    t.string "base_text", limit: 255
    t.string "emphasised_text", limit: 255
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "track_slugs"
    t.text "markdown"
    t.text "html"
    t.text "mailer_text"
    t.index ["partner_id"], name: "index_partner_adverts_on_partner_id"
  end

  create_table "partner_perks", force: :cascade do |t|
    t.string "uuid", limit: 255, null: false
    t.bigint "partner_id"
    t.integer "status", default: 0, null: false
    t.integer "num_clicks", default: 0, null: false
    t.string "preview_text", limit: 255, null: false
    t.string "general_url", limit: 255, null: false
    t.string "general_offer_summary_markdown", limit: 255, null: false
    t.string "general_offer_summary_html", limit: 255, null: false
    t.string "general_button_text", limit: 255, null: false
    t.string "general_offer_details", limit: 255, null: false
    t.citext "general_voucher_code"
    t.string "insiders_url", limit: 255
    t.string "insiders_offer_summary_markdown", limit: 255
    t.string "insiders_offer_summary_html", limit: 255
    t.string "insiders_button_text", limit: 255
    t.string "insiders_offer_details", limit: 255
    t.citext "insiders_voucher_code"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["partner_id"], name: "index_partner_perks_on_partner_id"
  end

  create_table "partners", force: :cascade do |t|
    t.string "name", limit: 255, null: false
    t.citext "slug", null: false
    t.text "headline"
    t.text "support_markdown"
    t.text "support_html"
    t.text "description_markdown", null: false
    t.text "description_html", null: false
    t.string "website_url", limit: 255, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["slug"], name: "index_partners_on_slug", unique: true
  end

  create_table "problem_reports", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "track_id"
    t.bigint "exercise_id"
    t.string "about_type", limit: 255
    t.bigint "about_id"
    t.integer "type", limit: 2, default: 0, null: false
    t.text "content_markdown", null: false
    t.text "content_html", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["about_type", "about_id"], name: "index_problem_reports_on_about"
    t.index ["exercise_id"], name: "index_problem_reports_on_exercise_id"
    t.index ["track_id"], name: "index_problem_reports_on_track_id"
    t.index ["user_id"], name: "index_problem_reports_on_user_id"
  end

  create_table "research_experiment_solutions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "experiment_id", null: false
    t.string "uuid", limit: 255, null: false
    t.bigint "exercise_id", null: false
    t.string "git_sha", limit: 255, null: false
    t.string "git_slug", limit: 255, null: false
    t.datetime "started_at", precision: 0
    t.datetime "finished_at", precision: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "difficulty_rating"
    t.index ["exercise_id"], name: "fk_rails_1be696c295"
    t.index ["experiment_id"], name: "fk_rails_8f6bde7fee"
    t.index ["user_id", "experiment_id", "exercise_id"], name: "research_solutions_uniq", unique: true
  end

  create_table "research_experiments", force: :cascade do |t|
    t.string "title", limit: 255, null: false
    t.citext "slug", null: false
    t.string "repo_url", limit: 255, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["slug"], name: "index_research_experiments_on_slug"
  end

  create_table "research_user_experiments", force: :cascade do |t|
    t.bigint "user_id"
    t.bigint "experiment_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.json "survey"
    t.index ["experiment_id"], name: "fk_rails_809b029224"
    t.index ["user_id", "experiment_id"], name: "index_research_user_experiments_on_user_id_and_experiment_id", unique: true
  end

  create_table "scratchpad_pages", force: :cascade do |t|
    t.string "about_type", limit: 255, null: false
    t.bigint "about_id", null: false
    t.bigint "user_id", null: false
    t.text "content_markdown", null: false
    t.text "content_html", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["about_type", "about_id"], name: "index_scratchpad_pages_on_about"
    t.index ["user_id"], name: "index_scratchpad_pages_on_user_id"
  end

  create_table "site_settings", force: :cascade do |t|
    t.boolean "maintenance_banner_enabled", default: false, null: false
    t.integer "maintenance_banner_minutes", default: 5, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "forum_enabled", default: false, null: false
    t.boolean "messages_enabled", default: false, null: false
  end

  create_table "site_tags", force: :cascade do |t|
    t.citext "tag", null: false
    t.string "description", limit: 255, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["tag"], name: "index_site_tags_on_tag", unique: true
  end

  create_table "site_updates", force: :cascade do |t|
    t.string "type", limit: 255, null: false
    t.string "uniqueness_key", limit: 255, null: false
    t.text "params", null: false
    t.integer "version", null: false
    t.text "rendering_data_cache", null: false
    t.bigint "track_id"
    t.bigint "exercise_id"
    t.bigint "author_id"
    t.bigint "pull_request_id"
    t.datetime "published_at", precision: 0, null: false
    t.string "title", limit: 255
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "description_markdown"
    t.text "description_html"
    t.index ["author_id"], name: "index_site_updates_on_author_id"
    t.index ["exercise_id"], name: "index_site_updates_on_exercise_id"
    t.index ["pull_request_id"], name: "index_site_updates_on_pull_request_id"
    t.index ["track_id", "published_at", "id"], name: "index_site_updates_on_track_id_and_published_at_and_id"
    t.index ["uniqueness_key"], name: "index_site_updates_on_uniqueness_key", unique: true
  end

  create_table "solution_assistant_conversations", force: :cascade do |t|
    t.bigint "solution_id", null: false
    t.bigint "user_id", null: false
    t.json "messages"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["solution_id"], name: "index_solution_assistant_conversations_on_solution_id", unique: true
    t.index ["user_id"], name: "index_solution_assistant_conversations_on_user_id"
  end

  create_table "solution_comments", force: :cascade do |t|
    t.bigint "solution_id", null: false
    t.bigint "user_id", null: false
    t.text "content_markdown", null: false
    t.text "content_html", null: false
    t.boolean "edited", default: false, null: false
    t.text "previous_content"
    t.boolean "deleted", default: false, null: false
    t.datetime "created_at", precision: 0, null: false
    t.datetime "updated_at", precision: 0, null: false
    t.string "uuid", limit: 255, null: false
    t.integer "moderation_status", limit: 2, default: 1, null: false
    t.index ["solution_id"], name: "fk_rails_f34a457d42"
    t.index ["user_id"], name: "index_solution_comments_on_user_id"
    t.index ["uuid"], name: "index_solution_comments_on_uuid", unique: true
  end

  create_table "solution_stars", force: :cascade do |t|
    t.bigint "solution_id", null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", precision: 0, null: false
    t.datetime "updated_at", precision: 0, null: false
    t.index ["solution_id", "user_id"], name: "index_solution_stars_on_solution_id_and_user_id", unique: true
    t.index ["user_id"], name: "index_solution_stars_on_user_id"
  end

  create_table "solution_tags", force: :cascade do |t|
    t.citext "tag", null: false
    t.bigint "solution_id", null: false
    t.bigint "exercise_id", null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "track_id", null: false
    t.index ["exercise_id"], name: "index_solution_tags_on_exercise_id"
    t.index ["solution_id", "tag"], name: "index_solution_tags_on_solution_id_and_tag", unique: true
    t.index ["track_id", "tag"], name: "index_solution_tags_on_track_id_and_tag"
    t.index ["track_id"], name: "index_solution_tags_on_track_id"
    t.index ["user_id"], name: "index_solution_tags_on_user_id"
  end

  create_table "solutions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "uuid", limit: 255, null: false
    t.bigint "exercise_id", null: false
    t.string "git_sha", limit: 255, null: false
    t.string "git_slug", limit: 255, null: false
    t.bigint "approved_by_id"
    t.datetime "downloaded_at", precision: 0
    t.datetime "completed_at", precision: 0
    t.datetime "published_at", precision: 0
    t.integer "num_reactions", default: 0, null: false
    t.text "reflection"
    t.datetime "created_at", precision: 0, null: false
    t.datetime "updated_at", precision: 0, null: false
    t.datetime "mentoring_requested_at", precision: 0
    t.boolean "show_on_profile", default: false, null: false
    t.boolean "allow_comments", default: false, null: false
    t.integer "num_comments", limit: 2, default: 0, null: false
    t.integer "num_stars", limit: 2, default: 0, null: false
    t.integer "num_views", default: 0, null: false
    t.integer "num_loc"
    t.bigint "published_iteration_id"
    t.integer "status", limit: 2, default: 0, null: false
    t.string "iteration_status", limit: 255
    t.integer "mentoring_status", limit: 2, default: 0, null: false
    t.string "snippet", limit: 1500
    t.integer "num_iterations", limit: 2, default: 0, null: false
    t.string "type", limit: 255, null: false
    t.string "public_uuid", limit: 255, null: false
    t.datetime "last_iterated_at", precision: 0
    t.string "git_important_files_hash", limit: 255, null: false
    t.string "unique_key", limit: 255, null: false
    t.integer "published_iteration_head_tests_status", default: 0, null: false
    t.integer "latest_iteration_head_tests_status", limit: 2, default: 0, null: false
    t.boolean "unlocked_help", default: false, null: false
    t.bigint "published_exercise_representation_id"
    t.index ["exercise_id", "approved_by_id", "completed_at", "mentoring_requested_at", "id"], name: "mentor_selection_idx_3"
    t.index ["exercise_id", "git_important_files_hash"], name: "index_solutions_on_exercise_id_and_git_important_files_hash"
    t.index ["exercise_id", "status", "num_stars", "updated_at"], name: "solutions_ex_stat_stars_upat"
    t.index ["exercise_id", "status", "published_iteration_head_tests_status", "id"], name: "index_other_comm_solutions"
    t.index ["exercise_id", "user_id"], name: "index_solutions_published_on_exercise_and_user", where: "((status = 3) AND (published_exercise_representation_id IS NOT NULL))", include: ["id", "published_exercise_representation_id"]
    t.index ["public_uuid"], name: "solutions_public_uuid"
    t.index ["published_exercise_representation_id", "status", "id"], name: "index_solutions_er_oldest", where: "(published_exercise_representation_id IS NOT NULL)"
    t.index ["published_exercise_representation_id", "status", "user_id"], name: "index_solutions_er_lookup", where: "(published_exercise_representation_id IS NOT NULL)"
    t.index ["published_iteration_id"], name: "fk_rails_16788386df"
    t.index ["unique_key"], name: "index_solutions_on_unique_key", unique: true
    t.index ["user_id", "exercise_id"], name: "index_solutions_on_user_id_and_exercise_id"
    t.index ["user_id", "status", "allow_comments"], name: "index_solutions_on_user_id_and_status_and_allow_comments"
    t.index ["user_id", "status", "exercise_id"], name: "index_solutions_on_user_id_and_status_and_exercise_id"
    t.index ["user_id", "status", "num_stars", "updated_at"], name: "index_solutions_profile_published_by_stars"
    t.index ["uuid"], name: "index_solutions_on_uuid"
  end

  create_table "streaming_events", force: :cascade do |t|
    t.string "title", limit: 255, null: false
    t.text "description", null: false
    t.datetime "starts_at", null: false
    t.datetime "ends_at", null: false
    t.string "youtube_id", limit: 255
    t.boolean "featured", default: false, null: false
    t.string "thumbnail_url", limit: 255
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["starts_at", "ends_at"], name: "index_streaming_events_on_starts_at_and_ends_at"
  end

  create_table "submission_ai_help_records", force: :cascade do |t|
    t.bigint "submission_id", null: false
    t.string "source", limit: 255, null: false
    t.text "advice_markdown", null: false
    t.text "advice_html", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["submission_id"], name: "fk_rails_76b9473637"
  end

  create_table "submission_analyses", force: :cascade do |t|
    t.bigint "submission_id", null: false
    t.integer "ops_status", limit: 2, null: false
    t.text "data"
    t.string "tooling_job_id", limit: 255, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "num_comments", limit: 2, default: 0, null: false
    t.bigint "track_id"
    t.text "tags_data"
    t.index ["submission_id"], name: "index_submission_analyses_on_submission_id"
    t.index ["tooling_job_id"], name: "index_submission_analyses_on_tooling_job_id", unique: true
    t.index ["track_id", "id"], name: "index_submission_analyses_on_track_id_and_id"
    t.index ["track_id", "num_comments"], name: "index_submission_analyses_on_track_id_and_num_comments"
    t.index ["track_id"], name: "index_submission_analyses_on_track_id"
  end

  create_table "submission_files", force: :cascade do |t|
    t.bigint "submission_id", null: false
    t.string "filename", limit: 255, null: false
    t.binary "file_contents"
    t.text "digest", null: false
    t.datetime "created_at", precision: 0, null: false
    t.datetime "updated_at", precision: 0, null: false
    t.string "uri", limit: 255, null: false
    t.index ["submission_id"], name: "fk_rails_d1aca45f2f"
  end

  create_table "submission_representations", force: :cascade do |t|
    t.bigint "submission_id", null: false
    t.string "tooling_job_id", limit: 255, null: false
    t.integer "ops_status", limit: 2, null: false
    t.text "ast"
    t.string "ast_digest", limit: 255
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "mentored_by_id"
    t.bigint "mentor_id"
    t.bigint "track_id"
    t.string "exercise_id_and_ast_digest_idx_cache", limit: 255
    t.integer "exercise_representer_version", limit: 2, default: 1, null: false
    t.index ["ast_digest"], name: "index_submission_representations_on_ast_digest"
    t.index ["exercise_id_and_ast_digest_idx_cache", "id"], name: "index_submission_representations_on_digest_and_id"
    t.index ["exercise_id_and_ast_digest_idx_cache", "submission_id"], name: "index_on_submission_representations_for_num_submissions"
    t.index ["exercise_id_and_ast_digest_idx_cache"], name: "index_ex_rep"
    t.index ["mentor_id"], name: "index_submission_representations_on_mentor_id", where: "(mentor_id IS NOT NULL)"
    t.index ["mentored_by_id"], name: "index_submission_representations_on_mentored_by_id", where: "(mentored_by_id IS NOT NULL)"
    t.index ["submission_id", "ast_digest"], name: "index_submission_representations_on_submission_id_ast_digest"
    t.index ["submission_id"], name: "index_submission_representations_on_submission_id"
    t.index ["tooling_job_id"], name: "index_submission_representations_on_tooling_job_id", unique: true
    t.index ["track_id"], name: "index_submission_representations_on_track_id"
  end

  create_table "submission_test_runs", force: :cascade do |t|
    t.string "uuid", limit: 255, null: false
    t.bigint "submission_id", null: false
    t.string "tooling_job_id", limit: 255, null: false
    t.string "status", limit: 255, null: false
    t.text "message"
    t.integer "ops_status", limit: 2, null: false
    t.text "raw_results", null: false
    t.integer "version", limit: 2, default: 0, null: false
    t.text "output"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "git_important_files_hash", limit: 50, null: false
    t.string "git_sha", limit: 50, null: false
    t.integer "track_id", limit: 2
    t.index ["git_important_files_hash", "submission_id"], name: "submissions-test-runs-git-optimiser-2"
    t.index ["submission_id", "git_important_files_hash"], name: "index_submission_test_run_on_submission_id_and_gifh"
    t.index ["submission_id"], name: "index_submission_test_runs_on_submission_id"
    t.index ["tooling_job_id"], name: "index_submission_test_runs_on_tooling_job_id", unique: true
    t.index ["track_id", "id"], name: "index_submission_test_runs_on_track_id_and_id"
    t.index ["uuid"], name: "index_submission_test_runs_on_uuid", unique: true
  end

  create_table "submissions", force: :cascade do |t|
    t.bigint "solution_id", null: false
    t.string "uuid", limit: 255, null: false
    t.integer "tests_status", default: 0, null: false
    t.integer "representation_status", default: 0, null: false
    t.integer "analysis_status", default: 0, null: false
    t.string "submitted_via", limit: 255, null: false
    t.string "git_slug", limit: 255, null: false
    t.string "git_sha", limit: 255, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "git_important_files_hash", limit: 50, null: false
    t.integer "track_id", limit: 2
    t.integer "exercise_id"
    t.integer "exercise_representer_version", limit: 2, default: 1, null: false
    t.bigint "approach_id"
    t.json "tags"
    t.index ["approach_id", "solution_id"], name: "index_submissions_with_approach", where: "(approach_id IS NOT NULL)"
    t.index ["exercise_id", "git_important_files_hash"], name: "index_submissions_on_exercise_id_and_git_important_files_hash"
    t.index ["solution_id"], name: "index_submissions_on_solution_id"
    t.index ["track_id", "exercise_id"], name: "index_submissions_on_track_id_and_exercise_id"
    t.index ["track_id", "tests_status"], name: "index_submissions_on_track_id_and_tests_status"
    t.index ["uuid"], name: "index_submissions_on_uuid", unique: true
  end

  create_table "task_items", force: :cascade do |t|
    t.bigint "task_id", null: false
    t.string "item_type", null: false
    t.bigint "item_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["item_type", "item_id"], name: "index_task_items_on_item", unique: true
    t.index ["task_id"], name: "index_task_items_on_task_id"
  end

  create_table "task_people", force: :cascade do |t|
    t.bigint "task_id", null: false
    t.bigint "user_id", null: false
    t.integer "role", limit: 2, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["task_id", "role", "user_id"], name: "index_task_people_on_task_id_and_role_and_user_id", unique: true
    t.index ["user_id"], name: "index_task_people_on_user_id"
  end

  create_table "task_watches", force: :cascade do |t|
    t.bigint "task_id", null: false
    t.bigint "user_id", null: false
    t.boolean "watching", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["task_id"], name: "index_task_watches_on_task_id"
    t.index ["user_id", "task_id"], name: "index_task_watches_on_user_id_and_task_id", unique: true
  end

  create_table "tasks", force: :cascade do |t|
    t.string "uuid", null: false
    t.string "title", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["uuid"], name: "index_tasks_on_uuid", unique: true
  end

  create_table "team_invitations", force: :cascade do |t|
    t.bigint "team_id", null: false
    t.bigint "invited_by_id", null: false
    t.citext "email", null: false
    t.datetime "created_at", precision: 0, null: false
    t.datetime "updated_at", precision: 0, null: false
    t.string "token", limit: 255, null: false
    t.index ["invited_by_id"], name: "fk_rails_654806c772"
    t.index ["team_id", "email"], name: "index_team_invitations_on_team_id_and_email", unique: true
  end

  create_table "team_memberships", force: :cascade do |t|
    t.bigint "team_id", null: false
    t.bigint "user_id", null: false
    t.boolean "admin", default: false, null: false
    t.datetime "created_at", precision: 0, null: false
    t.datetime "updated_at", precision: 0, null: false
    t.index ["team_id", "user_id"], name: "index_team_memberships_on_team_id_and_user_id", unique: true
    t.index ["team_id"], name: "fk_rails_61c29b529e"
    t.index ["user_id"], name: "fk_rails_5aba9331a7"
  end

  create_table "team_solutions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "team_id", null: false
    t.string "uuid", limit: 255, null: false
    t.bigint "exercise_id", null: false
    t.string "git_sha", limit: 255, null: false
    t.string "git_slug", limit: 255, null: false
    t.boolean "needs_feedback", default: false, null: false
    t.boolean "has_unseen_feedback", default: false, null: false
    t.integer "num_iterations", default: 0, null: false
    t.datetime "downloaded_at", precision: 0
    t.datetime "created_at", precision: 0, null: false
    t.datetime "updated_at", precision: 0, null: false
    t.index ["exercise_id"], name: "fk_rails_ba74ecfdce"
    t.index ["team_id"], name: "fk_rails_1c8d2e5b15"
    t.index ["user_id", "team_id", "exercise_id"], name: "index_team_solutions_on_user_id_and_team_id_and_exercise_id", unique: true
  end

  create_table "teams", force: :cascade do |t|
    t.string "name", limit: 255, null: false
    t.citext "slug", null: false
    t.datetime "created_at", precision: 0, null: false
    t.datetime "updated_at", precision: 0, null: false
    t.text "description"
    t.string "token", limit: 255, null: false
    t.boolean "url_join_allowed", default: true, null: false
    t.index ["slug"], name: "index_teams_on_slug", unique: true
    t.index ["token"], name: "index_teams_on_token", unique: true
  end

  create_table "track_concept_authorships", force: :cascade do |t|
    t.bigint "track_concept_id", null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["track_concept_id", "user_id"], name: "index_concept_authorships_concept_id_user_id", unique: true
    t.index ["track_concept_id"], name: "index_track_concept_authorships_on_track_concept_id"
    t.index ["user_id"], name: "index_track_concept_authorships_on_user_id"
  end

  create_table "track_concept_contributorships", force: :cascade do |t|
    t.bigint "track_concept_id", null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["track_concept_id", "user_id"], name: "index_concept_contributorships_concept_id_user_id", unique: true
    t.index ["track_concept_id"], name: "index_track_concept_contributorships_on_track_concept_id"
    t.index ["user_id"], name: "index_track_concept_contributorships_on_user_id"
  end

  create_table "track_concepts", force: :cascade do |t|
    t.bigint "track_id", null: false
    t.citext "slug", null: false
    t.string "uuid", limit: 255, null: false
    t.string "name", limit: 255, null: false
    t.string "blurb", limit: 350, null: false
    t.string "synced_to_git_sha", limit: 255, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["track_id"], name: "index_track_concepts_on_track_id"
    t.index ["uuid"], name: "index_track_concepts_on_uuid", unique: true
  end

  create_table "track_tags", force: :cascade do |t|
    t.bigint "track_id", null: false
    t.citext "tag", null: false
    t.boolean "enabled", default: true, null: false
    t.boolean "filterable", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "track_trophies", force: :cascade do |t|
    t.string "type", limit: 255, null: false
    t.json "valid_track_slugs"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "num_awardees", default: 0, null: false
    t.index ["type"], name: "index_track_trophies_on_type", unique: true
  end

  create_table "tracks", force: :cascade do |t|
    t.citext "slug", null: false
    t.string "title", limit: 255, null: false
    t.string "repo_url", limit: 255, null: false
    t.datetime "created_at", precision: 0, null: false
    t.datetime "updated_at", precision: 0, null: false
    t.boolean "active", default: true, null: false
    t.integer "median_wait_time"
    t.string "blurb", limit: 400, null: false
    t.string "synced_to_git_sha", limit: 255, null: false
    t.json "tags"
    t.integer "num_exercises", default: 0, null: false
    t.integer "num_concepts", default: 0, null: false
    t.integer "num_students", default: 0, null: false
    t.boolean "course", default: false, null: false
    t.boolean "has_test_runner", default: false, null: false
    t.boolean "has_representer", default: false, null: false
    t.boolean "has_analyzer", default: false, null: false
    t.integer "representer_version", limit: 2, default: 1, null: false
    t.string "intro_video_youtube_slug", limit: 255
    t.string "highlightjs_language", limit: 255
    t.index ["active"], name: "index_tracks_on_active"
    t.index ["slug"], name: "index_tracks_on_slug", unique: true
  end

  create_table "uploaded_image_references", force: :cascade do |t|
    t.bigint "uploaded_image_id", null: false
    t.string "referencer_type", null: false
    t.bigint "referencer_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["referencer_type", "referencer_id", "uploaded_image_id"], name: "index_uploaded_image_references_on_referencer_and_image", unique: true
    t.index ["uploaded_image_id"], name: "index_uploaded_image_references_on_uploaded_image_id"
  end

  create_table "uploaded_images", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "unreferenced_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.text "origin"
    t.bigint "discourse_id"
    t.index ["discourse_id"], name: "index_uploaded_images_on_discourse_id", unique: true
    t.index ["user_id"], name: "index_uploaded_images_on_user_id"
  end

  create_table "user_acquired_badges", force: :cascade do |t|
    t.string "uuid", limit: 255, null: false
    t.bigint "user_id", null: false
    t.bigint "badge_id", null: false
    t.boolean "revealed", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["badge_id"], name: "index_user_acquired_badges_on_badge_id"
    t.index ["user_id", "badge_id"], name: "index_user_acquired_badges_on_user_id_and_badge_id", unique: true
    t.index ["user_id"], name: "index_user_acquired_badges_on_user_id"
    t.index ["uuid"], name: "index_user_acquired_badges_on_uuid", unique: true
  end

  create_table "user_activities", force: :cascade do |t|
    t.string "type", limit: 255, null: false
    t.bigint "user_id", null: false
    t.bigint "track_id"
    t.bigint "exercise_id"
    t.bigint "solution_id"
    t.text "params", null: false
    t.datetime "occurred_at", precision: 0, null: false
    t.string "uniqueness_key", limit: 255, null: false
    t.integer "version", null: false
    t.text "rendering_data_cache", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["exercise_id"], name: "index_user_activities_on_exercise_id"
    t.index ["solution_id"], name: "index_user_activities_on_solution_id"
    t.index ["track_id"], name: "index_user_activities_on_track_id"
    t.index ["uniqueness_key"], name: "index_user_activities_on_uniqueness_key", unique: true
    t.index ["user_id", "track_id", "solution_id"], name: "index_user_activities_on_user_id_and_track_id_and_solution_id"
    t.index ["user_id", "track_id"], name: "index_user_activities_on_user_id_and_track_id"
    t.index ["user_id"], name: "index_user_activities_on_user_id"
  end

  create_table "user_auth_tokens", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "token", limit: 255, null: false
    t.datetime "created_at", precision: 0, null: false
    t.datetime "updated_at", precision: 0, null: false
    t.boolean "active", default: true, null: false
    t.index ["token"], name: "index_user_auth_tokens_on_token", unique: true
    t.index ["user_id", "active"], name: "index_user_auth_tokens_on_user_id_and_active"
    t.index ["user_id"], name: "fk_rails_0d66c22f4c"
  end

  create_table "user_block_domains", force: :cascade do |t|
    t.citext "domain", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["domain"], name: "index_user_block_domains_on_domain", unique: true
  end

  create_table "user_bootcamp_data", force: :cascade do |t|
    t.bigint "user_id"
    t.integer "num_views", default: 0, null: false
    t.datetime "last_viewed_at"
    t.datetime "started_enrolling_at"
    t.datetime "enrolled_at"
    t.string "package", limit: 255
    t.datetime "paid_at"
    t.string "payment_intent_id", limit: 255
    t.string "name", limit: 255
    t.citext "email"
    t.string "ppp_country", limit: 255
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "checkout_session_id", limit: 255
    t.text "utm"
    t.integer "part_1_level_idx", default: 0, null: false
    t.citext "access_code"
    t.integer "part_2_level_idx", default: 0, null: false
    t.boolean "enrolled_on_part_1", default: false, null: false
    t.boolean "enrolled_on_part_2", default: false, null: false
    t.integer "active_part", default: 1, null: false
    t.index ["user_id"], name: "index_user_bootcamp_data_on_user_id", unique: true
  end

  create_table "user_challenges", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "challenge_id", limit: 255, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "challenge_id"], name: "index_user_challenges_on_user_id_and_challenge_id", unique: true
    t.index ["user_id"], name: "index_user_challenges_on_user_id"
  end

  create_table "user_communication_preferences", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.boolean "email_on_mentor_replied_to_discussion_notification", default: true, null: false
    t.boolean "email_on_student_replied_to_discussion_notification", default: true, null: false
    t.boolean "email_on_student_added_iteration_notification", default: true, null: false
    t.datetime "created_at", precision: 0, null: false
    t.datetime "updated_at", precision: 0, null: false
    t.boolean "receive_product_updates", default: true, null: false
    t.boolean "email_on_remind_mentor", default: true, null: false
    t.boolean "email_on_new_solution_comment_for_solution_user_notification", default: true, null: false
    t.boolean "email_on_new_solution_comment_for_other_commenter_notification", default: true, null: false
    t.boolean "email_on_mentor_heartbeat", default: true, null: false
    t.string "token", limit: 255
    t.boolean "email_on_remind_about_solution", default: true, null: false
    t.boolean "email_on_mentor_started_discussion_notification", default: true, null: false
    t.boolean "email_on_general_update_notification", default: true, null: false
    t.boolean "email_on_acquired_badge_notification", default: true, null: false
    t.boolean "email_on_nudge_notification", default: true, null: false
    t.boolean "email_on_student_finished_discussion_notification", default: true, null: false
    t.boolean "email_on_mentor_finished_discussion_notification", default: true, null: false
    t.boolean "email_on_automated_feedback_added_notification", default: true, null: false
    t.boolean "email_about_fundraising_campaigns", default: true, null: false
    t.boolean "email_about_events", default: true, null: false
    t.boolean "email_about_insiders", default: true, null: false
    t.boolean "email_on_acquired_trophy_notification", default: true, null: false
    t.boolean "email_on_nudge_student_to_reply_in_discussion_notification", default: true, null: false
    t.boolean "email_on_nudge_mentor_to_reply_in_discussion_notification", default: true, null: false
    t.boolean "email_on_mentor_timed_out_discussion_notification", default: true, null: false
    t.boolean "email_on_student_timed_out_discussion_notification", default: true, null: false
    t.boolean "receive_onboarding_emails", default: true, null: false
    t.boolean "email_on_conversation_message_notification", default: true, null: false
    t.boolean "email_on_forum_post_notification", default: true, null: false
    t.boolean "email_on_forum_thread_notification", default: true, null: false
    t.boolean "email_on_forum_mention_notification", default: true, null: false
    t.index ["token"], name: "index_user_communication_preferences_on_token"
    t.index ["user_id"], name: "fk_rails_65642a5510"
  end

  create_table "user_data", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.text "bio"
    t.json "roles"
    t.integer "insiders_status", limit: 2, default: 0, null: false
    t.citext "github_username"
    t.string "stripe_customer_id", limit: 255
    t.string "paypal_payer_id", limit: 255
    t.string "discord_uid", limit: 255
    t.datetime "accepted_privacy_policy_at"
    t.datetime "accepted_terms_at"
    t.datetime "became_mentor_at"
    t.datetime "joined_research_at"
    t.datetime "first_donated_at"
    t.date "last_visited_on"
    t.integer "num_solutions_mentored", default: 0, null: false
    t.integer "mentor_satisfaction_percentage", limit: 2
    t.integer "total_donated_in_cents", default: 0
    t.boolean "show_on_supporters_page", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.json "cache"
    t.integer "email_status", limit: 2, default: 0, null: false
    t.integer "seniority", limit: 2
    t.citext "bootcamp_affiliate_coupon_code"
    t.citext "bootcamp_free_coupon_code"
    t.boolean "bootcamp_attendee", default: false, null: false
    t.boolean "bootcamp_mentor", default: false, null: false
    t.string "locale", limit: 255
    t.text "translator_locales"
    t.bigint "sign_up_track_id"
    t.virtual "has_roles", type: :boolean, as: "(COALESCE(\nCASE\n    WHEN (json_typeof(roles) = 'array'::text) THEN json_array_length(roles)\n    ELSE NULL::integer\nEND, 0) > 0)", stored: true
    t.index ["discord_uid"], name: "index_user_data_on_discord_uid", unique: true, where: "(discord_uid IS NOT NULL)"
    t.index ["first_donated_at"], name: "index_user_data_on_first_donated_at", where: "(first_donated_at IS NOT NULL)"
    t.index ["github_username"], name: "index_user_data_on_github_username", unique: true
    t.index ["has_roles"], name: "index_user_data_on_has_roles"
    t.index ["insiders_status"], name: "index_user_data_on_insiders_status"
    t.index ["last_visited_on"], name: "index_user_data_on_last_visited_on"
    t.index ["paypal_payer_id"], name: "index_user_data_on_paypal_payer_id", unique: true, where: "(paypal_payer_id IS NOT NULL)"
    t.index ["seniority"], name: "index_user_data_on_seniority"
    t.index ["show_on_supporters_page", "first_donated_at", "user_id"], name: "index_user_data_supporters-page", where: "(first_donated_at IS NOT NULL)"
    t.index ["sign_up_track_id"], name: "index_user_data_on_sign_up_track_id", where: "(sign_up_track_id IS NOT NULL)"
    t.index ["stripe_customer_id"], name: "index_user_data_on_stripe_customer_id", unique: true, where: "(stripe_customer_id IS NOT NULL)"
    t.index ["user_id"], name: "index_user_data_on_user_id", unique: true
  end

  create_table "user_dismissed_introducers", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "slug", limit: 255, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "slug"], name: "index_user_dismissed_introducers_on_user_id_and_slug", unique: true
    t.index ["user_id"], name: "index_user_dismissed_introducers_on_user_id"
  end

  create_table "user_github_solution_syncers", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "installation_id", null: false
    t.string "repo_full_name", limit: 255, null: false
    t.boolean "enabled", default: true, null: false
    t.boolean "sync_on_iteration_creation", default: true, null: false
    t.boolean "sync_exercise_files", null: false
    t.integer "processing_method", default: 1, null: false
    t.string "main_branch_name", limit: 255, default: "main", null: false
    t.string "commit_message_template", limit: 255, null: false
    t.string "path_template", limit: 255, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "commit_as_user", default: true, null: false
    t.index ["user_id"], name: "index_user_github_solution_syncers_on_user_id", unique: true
  end

  create_table "user_mailshots", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "mailshot_slug", limit: 255
    t.integer "email_status", limit: 2, default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "mailshot_id", null: false
    t.index ["email_status"], name: "index_user_mailshots_on_email_status"
    t.index ["mailshot_id"], name: "fk_rails_9ddeeadfc0"
    t.index ["user_id", "mailshot_id"], name: "index_user_mailshots_on_user_id_and_mailshot_id", unique: true
    t.index ["user_id"], name: "index_user_mailshots_on_user_id"
  end

  create_table "user_notifications", force: :cascade do |t|
    t.string "uuid", limit: 255, null: false
    t.bigint "user_id", null: false
    t.bigint "track_id"
    t.bigint "exercise_id"
    t.integer "status", limit: 2, default: 0, null: false
    t.string "path", limit: 255, null: false
    t.string "type", limit: 255, null: false
    t.integer "version", null: false
    t.text "params", null: false
    t.integer "email_status", limit: 2, default: 0, null: false
    t.string "uniqueness_key", limit: 255, null: false
    t.text "rendering_data_cache", null: false
    t.datetime "read_at", precision: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "moderated_content_type"
    t.bigint "moderated_content_id"
    t.index ["exercise_id"], name: "index_user_notifications_on_exercise_id"
    t.index ["moderated_content_type", "moderated_content_id"], name: "idx_user_notifications_on_moderated_content"
    t.index ["track_id"], name: "index_user_notifications_on_track_id"
    t.index ["type", "user_id"], name: "index_user_notifications_on_type_and_user_id"
    t.index ["uniqueness_key"], name: "index_user_notifications_on_uniqueness_key", unique: true
    t.index ["user_id", "status", "id"], name: "index_user_notifications_on_user_id_and_status_and_id"
    t.index ["user_id", "status"], name: "index_user_notifications_on_user_id_and_status"
    t.index ["user_id"], name: "index_user_notifications_on_user_id"
    t.index ["uuid"], name: "index_user_notifications_on_uuid", unique: true
  end

  create_table "user_preferences", force: :cascade do |t|
    t.bigint "user_id"
    t.boolean "auto_update_exercises", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "theme", limit: 255
    t.boolean "allow_comments_on_published_solutions", default: false, null: false
    t.boolean "hide_website_adverts", default: false, null: false
    t.index ["user_id"], name: "index_user_preferences_on_user_id", unique: true
  end

  create_table "user_profiles", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "display_name", limit: 255
    t.string "twitter", limit: 255
    t.string "website", limit: 255
    t.string "github", limit: 255
    t.string "linkedin", limit: 255
    t.string "medium", limit: 255
    t.datetime "created_at", precision: 0, null: false
    t.datetime "updated_at", precision: 0, null: false
    t.index ["user_id"], name: "fk_rails_e424190865"
    t.index ["user_id"], name: "index_user_profiles_on_user_id", unique: true
  end

  create_table "user_reputation_periods", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "track_id", null: false
    t.integer "about", limit: 2, null: false
    t.integer "period", limit: 2, null: false
    t.integer "category", limit: 2, null: false
    t.integer "reputation", default: 0, null: false
    t.citext "user_handle"
    t.boolean "dirty", default: true, null: false
    t.integer "num_tokens", default: 0, null: false
    t.index ["dirty"], name: "index_user_reputation_periods_sweeper"
    t.index ["period", "category", "about", "reputation"], name: "search-2-desc", order: { reputation: :desc }
    t.index ["period", "category", "about", "track_id", "reputation", "id"], name: "search-5-desc", order: { reputation: :desc }
    t.index ["period", "category", "about", "track_id", "reputation"], name: "search-1"
    t.index ["period", "category", "about", "track_id", "reputation"], name: "search-1-desc", order: { reputation: :desc }
    t.index ["period", "category", "about", "track_id", "user_handle", "reputation"], name: "search-3"
    t.index ["period", "category", "about", "track_id", "user_handle", "reputation"], name: "search-3-desc", order: { reputation: :desc }
    t.index ["period", "category", "about", "track_id", "user_id", "reputation"], name: "search-7-desc", order: { reputation: :desc }
    t.index ["period", "category", "about", "user_id", "reputation"], name: "search-6-desc", order: { reputation: :desc }
    t.index ["user_id", "period", "category", "about", "track_id"], name: "unique", unique: true
    t.index ["user_id"], name: "index_user_reputation_periods_on_user_id"
  end

  create_table "user_reputation_tokens", force: :cascade do |t|
    t.string "uuid", limit: 255, null: false
    t.string "type", limit: 255, null: false
    t.bigint "user_id", null: false
    t.bigint "exercise_id"
    t.bigint "track_id"
    t.string "uniqueness_key", limit: 255, null: false
    t.integer "value", null: false
    t.string "reason", limit: 255, null: false
    t.string "category", limit: 255, null: false
    t.text "params", null: false
    t.string "level", limit: 255
    t.integer "version", null: false
    t.text "rendering_data_cache", null: false
    t.string "external_url", limit: 255
    t.boolean "seen", default: false, null: false
    t.date "earned_on", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["earned_on"], name: "index_user_reputation_tokens_sweeper"
    t.index ["exercise_id"], name: "index_user_reputation_tokens_on_exercise_id"
    t.index ["track_id", "category", "external_url"], name: "index_user_reputation_tokens_on_track_id_category_external_url"
    t.index ["track_id"], name: "index_user_reputation_tokens_on_track_id"
    t.index ["uniqueness_key", "user_id"], name: "index_user_reputation_tokens_on_uniqueness_key_and_user_id", unique: true
    t.index ["user_id", "category", "earned_on"], name: "index_user_reputation_tokens_on_user_id_category_earned_on"
    t.index ["user_id", "category", "id"], name: "index_user_reputation_tokens_on_user_id_and_category_and_id"
    t.index ["user_id", "category", "track_id", "value"], name: "index_user_reputation_tokens_profile-sort-covering"
    t.index ["user_id", "category"], name: "index_user_reputation_tokens_on_user_id_and_category"
    t.index ["user_id", "earned_on", "type"], name: "index_user_reputation_tokens_query_3"
    t.index ["user_id", "id"], name: "index_user_reputation_tokens_on_user_id_and_id"
    t.index ["user_id", "seen", "id"], name: "index_user_reputation_tokens_on_user_id_and_seen_and_id"
    t.index ["user_id", "seen"], name: "index_user_reputation_tokens_on_user_id_and_seen"
    t.index ["user_id", "track_id", "earned_on", "type"], name: "index_user_reputation_tokens_query_4"
    t.index ["user_id", "track_id", "id"], name: "index_user_reputation_tokens_on_user_id_and_track_id_and_id"
    t.index ["user_id", "track_id", "type"], name: "index_user_reputation_tokens_query_2"
    t.index ["user_id", "track_id", "value"], name: "rep_all_values_covering"
    t.index ["user_id", "type"], name: "index_user_reputation_tokens_query_1"
    t.index ["user_id", "value"], name: "index_user_reputation_tokens_on_user_id_and_value"
    t.index ["uuid"], name: "index_user_reputation_tokens_on_uuid", unique: true
  end

  create_table "user_track_acquired_trophies", force: :cascade do |t|
    t.string "uuid", limit: 255, null: false
    t.bigint "user_id", null: false
    t.bigint "track_id", null: false
    t.bigint "trophy_id", null: false
    t.boolean "revealed", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["trophy_id"], name: "index_user_track_acquired_trophies_on_trophy_id"
    t.index ["user_id", "trophy_id", "track_id"], name: "index_user_track_acquired_trophies_uniq_guard", unique: true
    t.index ["user_id"], name: "index_user_track_acquired_trophies_on_user_id"
    t.index ["uuid"], name: "index_user_track_acquired_trophies_on_uuid", unique: true
  end

  create_table "user_track_mentorships", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "track_id", null: false
    t.text "bio"
    t.datetime "created_at", precision: 0, null: false
    t.datetime "updated_at", precision: 0, null: false
    t.boolean "last_viewed", default: false, null: false
    t.integer "num_finished_discussions", default: 0, null: false
    t.boolean "automator", default: false, null: false
    t.index ["track_id"], name: "fk_rails_4a81f96f88"
    t.index ["user_id", "track_id"], name: "index_user_track_mentorships_on_user_id_and_track_id", unique: true
    t.index ["user_id"], name: "fk_rails_283ecc719a"
  end

  create_table "user_track_viewed_community_solutions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "track_id", null: false
    t.bigint "solution_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "exercise_id", null: false
    t.index ["exercise_id"], name: "index_user_track_viewed_community_solutions_on_exercise_id"
    t.index ["solution_id"], name: "index_user_track_viewed_community_solutions_on_solution_id"
    t.index ["track_id"], name: "index_user_track_viewed_community_solutions_on_track_id"
    t.index ["user_id", "track_id", "solution_id"], name: "index_user_track_viewed_community_solutions_uniq", unique: true
    t.index ["user_id"], name: "index_user_track_viewed_community_solutions_on_user_id"
  end

  create_table "user_track_viewed_exercise_approaches", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "track_id", null: false
    t.bigint "approach_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "exercise_id", null: false
    t.index ["approach_id"], name: "index_user_track_viewed_exercise_approaches_on_approach_id"
    t.index ["exercise_id"], name: "index_user_track_viewed_exercise_approaches_on_exercise_id"
    t.index ["track_id"], name: "index_user_track_viewed_exercise_approaches_on_track_id"
    t.index ["user_id", "track_id", "approach_id"], name: "index_user_track_viewed_exercise_approaches_uniq", unique: true
    t.index ["user_id"], name: "index_user_track_viewed_exercise_approaches_on_user_id"
  end

  create_table "user_tracks", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "track_id", null: false
    t.boolean "anonymous_during_mentoring", default: false, null: false
    t.string "avatar_url", limit: 255
    t.datetime "created_at", precision: 0, null: false
    t.datetime "updated_at", precision: 0, null: false
    t.string "summary_key", limit: 255
    t.text "summary_data"
    t.datetime "last_touched_at", null: false
    t.boolean "practice_mode", default: false, null: false
    t.text "objectives"
    t.integer "reputation", default: 0, null: false
    t.index ["track_id", "reputation", "user_id"], name: "index_user_tracks_track_reputation_user"
    t.index ["track_id", "user_id"], name: "index_user_tracks_on_track_id_and_user_id", unique: true
    t.index ["track_id", "user_id"], name: "index_user_tracks_with_reputation", where: "(reputation > 0)", include: ["reputation"]
    t.index ["user_id"], name: "fk_rails_99e944edbc"
  end

  create_table "user_watched_videos", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.integer "video_provider", null: false
    t.string "video_id", limit: 255, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "context", limit: 255
    t.index ["context"], name: "index_user_watched_videos_on_context"
    t.index ["user_id", "video_provider", "video_id"], name: "user_watched_videos_uniq", unique: true
    t.index ["user_id"], name: "index_user_watched_videos_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "name", limit: 255, null: false
    t.citext "handle", null: false
    t.string "avatar_url", limit: 255
    t.citext "email", default: "", null: false
    t.string "encrypted_password", limit: 255, default: "", null: false
    t.string "reset_password_token", limit: 190
    t.datetime "reset_password_sent_at", precision: 0
    t.datetime "remember_created_at", precision: 0
    t.string "confirmation_token", limit: 190
    t.datetime "confirmed_at", precision: 0
    t.datetime "confirmation_sent_at", precision: 0
    t.citext "unconfirmed_email"
    t.string "provider", limit: 255
    t.string "uid", limit: 255
    t.datetime "created_at", precision: 0, null: false
    t.datetime "updated_at", precision: 0, null: false
    t.boolean "dark_code_theme", default: false, null: false
    t.boolean "default_allow_comments"
    t.datetime "deleted_at", precision: 0
    t.string "location", limit: 255
    t.string "pronouns", limit: 255
    t.integer "reputation", default: 0, null: false
    t.integer "flair", limit: 2
    t.integer "version", limit: 2, default: 0, null: false
    t.integer "moderation_status", limit: 2, default: 0, null: false
    t.string "flairs", default: [], null: false, array: true
    t.index "lower((handle)::text) text_pattern_ops", name: "index_users_on_lower_handle_pattern", include: ["id", "handle"]
    t.index ["confirmation_token"], name: "index_users_on_confirmation_token", unique: true
    t.index ["created_at"], name: "index_users_on_created_at"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["handle"], name: "index_users_on_handle", unique: true
    t.index ["moderation_status"], name: "index_users_on_moderation_status", where: "(moderation_status <> 0)"
    t.index ["provider", "uid"], name: "index_users_on_provider_and_uid", unique: true
    t.index ["reputation"], name: "index_users_on_reputation"
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true, where: "(reset_password_token IS NOT NULL)"
    t.index ["unconfirmed_email"], name: "index_users_on_unconfirmed_email", where: "(unconfirmed_email IS NOT NULL)"
  end

  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "blog_posts", "users", column: "author_id"
  add_foreign_key "bootcamp_concepts", "bootcamp_concepts", column: "parent_id"
  add_foreign_key "bootcamp_exercise_concepts", "bootcamp_concepts", column: "concept_id"
  add_foreign_key "bootcamp_exercise_concepts", "bootcamp_exercises", column: "exercise_id"
  add_foreign_key "bootcamp_submissions", "bootcamp_solutions", column: "solution_id"
  add_foreign_key "bootcamp_user_projects", "bootcamp_projects", column: "project_id"
  add_foreign_key "community_stories", "users", column: "interviewee_id"
  add_foreign_key "community_stories", "users", column: "interviewer_id"
  add_foreign_key "community_videos", "exercises"
  add_foreign_key "community_videos", "tracks"
  add_foreign_key "community_videos", "users", column: "author_id"
  add_foreign_key "community_videos", "users", column: "submitted_by_id"
  add_foreign_key "conversation_messages", "conversations"
  add_foreign_key "conversation_messages", "users"
  add_foreign_key "conversation_participants", "conversations"
  add_foreign_key "conversation_participants", "users"
  add_foreign_key "documents", "tracks"
  add_foreign_key "donations_payments", "donations_subscriptions", column: "subscription_id"
  add_foreign_key "donations_payments", "users"
  add_foreign_key "donations_subscriptions", "users"
  add_foreign_key "exercise_approach_authorships", "exercise_approaches"
  add_foreign_key "exercise_approach_authorships", "users"
  add_foreign_key "exercise_approach_contributorships", "exercise_approaches"
  add_foreign_key "exercise_approach_contributorships", "users"
  add_foreign_key "exercise_approach_introduction_authorships", "exercises"
  add_foreign_key "exercise_approach_introduction_authorships", "users"
  add_foreign_key "exercise_approach_introduction_contributorships", "exercises"
  add_foreign_key "exercise_approach_introduction_contributorships", "users"
  add_foreign_key "exercise_approaches", "exercises"
  add_foreign_key "exercise_article_authorships", "exercise_articles"
  add_foreign_key "exercise_article_authorships", "users"
  add_foreign_key "exercise_article_contributorships", "exercise_articles"
  add_foreign_key "exercise_article_contributorships", "users"
  add_foreign_key "exercise_articles", "exercises"
  add_foreign_key "exercise_authorships", "exercises"
  add_foreign_key "exercise_authorships", "users"
  add_foreign_key "exercise_contributorships", "exercises"
  add_foreign_key "exercise_contributorships", "users"
  add_foreign_key "exercise_practiced_concepts", "exercises"
  add_foreign_key "exercise_practiced_concepts", "track_concepts"
  add_foreign_key "exercise_prerequisites", "exercises"
  add_foreign_key "exercise_prerequisites", "track_concepts"
  add_foreign_key "exercise_representations", "exercises"
  add_foreign_key "exercise_representations", "submissions", column: "source_submission_id"
  add_foreign_key "exercise_representations", "tracks"
  add_foreign_key "exercise_representations", "users", column: "feedback_author_id"
  add_foreign_key "exercise_representations", "users", column: "feedback_editor_id"
  add_foreign_key "exercise_tags", "exercises"
  add_foreign_key "exercise_taught_concepts", "exercises"
  add_foreign_key "exercise_taught_concepts", "track_concepts"
  add_foreign_key "exercises", "tracks"
  add_foreign_key "forum_category_watches", "exercises"
  add_foreign_key "forum_category_watches", "tracks"
  add_foreign_key "forum_category_watches", "users"
  add_foreign_key "forum_drafts", "users"
  add_foreign_key "forum_likes", "forum_posts", column: "post_id"
  add_foreign_key "forum_likes", "users"
  add_foreign_key "forum_post_revisions", "forum_posts", column: "post_id"
  add_foreign_key "forum_post_revisions", "users"
  add_foreign_key "forum_posts", "forum_posts", column: "reply_to_post_id"
  add_foreign_key "forum_posts", "forum_threads", column: "thread_id"
  add_foreign_key "forum_posts", "users"
  add_foreign_key "forum_thread_anonymous_views", "forum_threads", column: "thread_id"
  add_foreign_key "forum_thread_readings", "forum_threads", column: "thread_id"
  add_foreign_key "forum_thread_readings", "users"
  add_foreign_key "forum_thread_watches", "forum_threads", column: "thread_id"
  add_foreign_key "forum_thread_watches", "users"
  add_foreign_key "forum_threads", "exercises"
  add_foreign_key "forum_threads", "forum_posts", column: "resolution_post_id"
  add_foreign_key "forum_threads", "tracks"
  add_foreign_key "forum_threads", "users"
  add_foreign_key "forum_threads", "users", column: "last_post_user_id"
  add_foreign_key "forum_threads", "users", column: "resolution_marked_by_id", on_delete: :nullify
  add_foreign_key "github_issue_labels", "github_issues"
  add_foreign_key "github_pull_request_reviews", "github_pull_requests"
  add_foreign_key "github_team_members", "tracks"
  add_foreign_key "github_team_members", "users"
  add_foreign_key "mentor_discussion_posts", "iterations"
  add_foreign_key "mentor_discussion_posts", "mentor_discussions", column: "discussion_id"
  add_foreign_key "mentor_discussion_posts", "users"
  add_foreign_key "mentor_discussions", "mentor_requests", column: "request_id"
  add_foreign_key "mentor_discussions", "solutions"
  add_foreign_key "mentor_discussions", "users", column: "mentor_id"
  add_foreign_key "mentor_request_locks", "mentor_requests", column: "request_id"
  add_foreign_key "mentor_requests", "solutions"
  add_foreign_key "mentor_student_relationships", "users", column: "mentor_id"
  add_foreign_key "mentor_student_relationships", "users", column: "student_id"
  add_foreign_key "mentor_testimonials", "mentor_discussions", column: "discussion_id"
  add_foreign_key "mentor_testimonials", "users", column: "mentor_id"
  add_foreign_key "mentor_testimonials", "users", column: "student_id"
  add_foreign_key "moderation_actions", "users"
  add_foreign_key "moderation_actions", "users", column: "actor_id"
  add_foreign_key "moderation_checks", "users"
  add_foreign_key "moderation_items", "users"
  add_foreign_key "moderation_items", "users", column: "reporter_id"
  add_foreign_key "moderation_items", "users", column: "resolved_by_id"
  add_foreign_key "oauth_access_grants", "oauth_applications", column: "application_id"
  add_foreign_key "oauth_access_tokens", "oauth_applications", column: "application_id"
  add_foreign_key "partner_adverts", "partners"
  add_foreign_key "partner_perks", "partners"
  add_foreign_key "problem_reports", "exercises"
  add_foreign_key "problem_reports", "tracks"
  add_foreign_key "problem_reports", "users"
  add_foreign_key "research_experiment_solutions", "exercises"
  add_foreign_key "research_experiment_solutions", "research_experiments", column: "experiment_id"
  add_foreign_key "research_user_experiments", "research_experiments", column: "experiment_id"
  add_foreign_key "scratchpad_pages", "users"
  add_foreign_key "site_updates", "exercises"
  add_foreign_key "site_updates", "github_pull_requests", column: "pull_request_id"
  add_foreign_key "site_updates", "tracks"
  add_foreign_key "site_updates", "users", column: "author_id"
  add_foreign_key "solution_assistant_conversations", "solutions"
  add_foreign_key "solution_assistant_conversations", "users"
  add_foreign_key "solution_comments", "solutions"
  add_foreign_key "solution_tags", "exercises"
  add_foreign_key "solution_tags", "solutions"
  add_foreign_key "solution_tags", "tracks"
  add_foreign_key "solutions", "exercise_representations", column: "published_exercise_representation_id", on_delete: :nullify
  add_foreign_key "solutions", "exercises"
  add_foreign_key "solutions", "iterations", column: "published_iteration_id"
  add_foreign_key "solutions", "users"
  add_foreign_key "submission_ai_help_records", "submissions"
  add_foreign_key "submission_analyses", "submissions"
  add_foreign_key "submission_analyses", "tracks"
  add_foreign_key "submission_files", "submissions"
  add_foreign_key "submission_representations", "submissions"
  add_foreign_key "submission_representations", "users", column: "mentor_id"
  add_foreign_key "submission_representations", "users", column: "mentored_by_id"
  add_foreign_key "submission_test_runs", "submissions"
  add_foreign_key "submissions", "exercise_approaches", column: "approach_id", on_delete: :nullify
  add_foreign_key "submissions", "solutions"
  add_foreign_key "task_items", "tasks", on_delete: :cascade
  add_foreign_key "task_people", "tasks", on_delete: :cascade
  add_foreign_key "task_people", "users", on_delete: :cascade
  add_foreign_key "task_watches", "tasks", on_delete: :cascade
  add_foreign_key "task_watches", "users", on_delete: :cascade
  add_foreign_key "team_invitations", "teams"
  add_foreign_key "team_memberships", "teams"
  add_foreign_key "team_solutions", "exercises"
  add_foreign_key "team_solutions", "teams"
  add_foreign_key "track_concept_authorships", "track_concepts"
  add_foreign_key "track_concept_authorships", "users"
  add_foreign_key "track_concept_contributorships", "track_concepts"
  add_foreign_key "track_concept_contributorships", "users"
  add_foreign_key "track_concepts", "tracks"
  add_foreign_key "uploaded_image_references", "uploaded_images", on_delete: :cascade
  add_foreign_key "uploaded_images", "users"
  add_foreign_key "user_acquired_badges", "badges"
  add_foreign_key "user_acquired_badges", "users"
  add_foreign_key "user_activities", "exercises"
  add_foreign_key "user_activities", "solutions"
  add_foreign_key "user_activities", "tracks"
  add_foreign_key "user_activities", "users"
  add_foreign_key "user_auth_tokens", "users"
  add_foreign_key "user_bootcamp_data", "users"
  add_foreign_key "user_communication_preferences", "users"
  add_foreign_key "user_data", "tracks", column: "sign_up_track_id"
  add_foreign_key "user_dismissed_introducers", "users"
  add_foreign_key "user_github_solution_syncers", "users"
  add_foreign_key "user_mailshots", "mailshots"
  add_foreign_key "user_notifications", "exercises"
  add_foreign_key "user_notifications", "tracks"
  add_foreign_key "user_notifications", "users"
  add_foreign_key "user_preferences", "users"
  add_foreign_key "user_profiles", "users"
  add_foreign_key "user_reputation_periods", "users"
  add_foreign_key "user_reputation_tokens", "exercises"
  add_foreign_key "user_reputation_tokens", "tracks"
  add_foreign_key "user_reputation_tokens", "users"
  add_foreign_key "user_track_mentorships", "tracks"
  add_foreign_key "user_track_mentorships", "users"
  add_foreign_key "user_track_viewed_community_solutions", "exercises"
  add_foreign_key "user_track_viewed_community_solutions", "solutions"
  add_foreign_key "user_track_viewed_community_solutions", "tracks"
  add_foreign_key "user_track_viewed_community_solutions", "users"
  add_foreign_key "user_track_viewed_exercise_approaches", "exercise_approaches", column: "approach_id"
  add_foreign_key "user_track_viewed_exercise_approaches", "exercises"
  add_foreign_key "user_track_viewed_exercise_approaches", "tracks"
  add_foreign_key "user_track_viewed_exercise_approaches", "users"
  add_foreign_key "user_tracks", "tracks"
  add_foreign_key "user_tracks", "users"
end
