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

ActiveRecord::Schema[8.1].define(version: 2026_12_07_190430) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "uuid-ossp"

  create_table "access_tokens", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.string "token_digest", null: false
    t.string "scopes", default: [], null: false, array: true
    t.datetime "last_used_at"
    t.datetime "expires_at"
    t.datetime "revoked_at"
    t.uuid "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["token_digest"], name: "index_access_tokens_on_token_digest", unique: true
    t.index ["user_id"], name: "index_access_tokens_on_user_id"
  end

  create_table "account_agents", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.uuid "agent_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["agent_id"], name: "index_account_agents_on_agent_id"
    t.index ["user_id", "agent_id"], name: "index_account_agents_on_user_id_and_agent_id", unique: true
  end

  create_table "agent_runs", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "base_commit", null: false
    t.string "status", default: "queued", null: false
    t.string "failure_reason"
    t.text "prompt", null: false
    t.text "test_command", null: false
    t.text "summary"
    t.binary "diff"
    t.text "test_output"
    t.integer "test_exit_code"
    t.datetime "started_at"
    t.datetime "finished_at"
    t.uuid "task_id", null: false
    t.uuid "repository_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.uuid "pull_request_id"
    t.string "base_branch"
    t.jsonb "agent_profiles", default: [], null: false
    t.index ["pull_request_id"], name: "index_agent_runs_on_pull_request_id", unique: true
    t.index ["repository_id"], name: "index_agent_runs_on_repository_id"
    t.index ["task_id"], name: "index_agent_runs_on_active_task", unique: true, where: "((status)::text = ANY ((ARRAY['queued'::character varying, 'running'::character varying])::text[]))"
    t.index ["task_id"], name: "index_agent_runs_on_task_id"
    t.check_constraint "status::text = ANY (ARRAY['queued'::character varying, 'running'::character varying, 'succeeded'::character varying, 'failed'::character varying]::text[])", name: "agent_runs_status_check"
  end

  create_table "agents", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "name", null: false
    t.text "instructions", null: false
    t.index ["name"], name: "index_agents_on_name", unique: true
  end

  create_table "countries", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.string "phone_code", null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "lower((name)::text)", name: "index_countries_on_lower_name", unique: true
  end

  create_table "label_repositories", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "label_id", null: false
    t.uuid "repository_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["label_id", "repository_id"], name: "index_label_repositories_on_label_and_repository", unique: true
    t.index ["label_id"], name: "index_label_repositories_on_label_id"
    t.index ["repository_id"], name: "index_label_repositories_on_repository_id"
  end

  create_table "labelings", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "label_id", null: false
    t.string "labelable_type", null: false
    t.uuid "labelable_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["label_id"], name: "index_labelings_on_label_id"
    t.index ["labelable_type", "labelable_id", "label_id"], name: "index_labelings_on_labelable_and_label", unique: true
    t.check_constraint "labelable_type::text = ANY (ARRAY['Task'::character varying, 'PullRequest'::character varying]::text[])", name: "labelings_labelable_type_check"
  end

  create_table "labels", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.uuid "user_id", null: false
    t.index "user_id, lower((name)::text)", name: "index_labels_on_user_and_lower_name", unique: true
    t.index ["user_id"], name: "index_labels_on_user_id"
  end

  create_table "languages", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "lower((name)::text)", name: "index_languages_on_lower_name", unique: true
  end

  create_table "licenses", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "key", null: false
    t.string "name", null: false
    t.string "status", default: "active", null: false
    t.text "description", default: "", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_licenses_on_key", unique: true
    t.check_constraint "status::text = ANY (ARRAY['active'::character varying, 'inactive'::character varying]::text[])", name: "licenses_status_check"
  end

  create_table "provider_credentials", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "status", default: "unverified", null: false
    t.string "provider", null: false
    t.string "last_error"
    t.text "api_key", null: false
    t.datetime "validated_at"
    t.uuid "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "provider"], name: "index_provider_credentials_on_user_id_and_provider", unique: true
    t.check_constraint "provider::text = ANY (ARRAY['deepseek'::character varying, 'anthropic'::character varying, 'openai'::character varying, 'gemini'::character varying, 'grok'::character varying, 'kimi'::character varying]::text[])", name: "provider_credentials_provider_check"
    t.check_constraint "status::text = ANY (ARRAY['unverified'::character varying, 'valid'::character varying, 'invalid'::character varying]::text[])", name: "provider_credentials_status_check"
  end

  create_table "pull_request_comments", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.text "body", null: false
    t.uuid "user_id", null: false
    t.uuid "pull_request_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["pull_request_id"], name: "index_pull_request_comments_on_pull_request_id"
    t.index ["user_id"], name: "index_pull_request_comments_on_user_id"
  end

  create_table "pull_requests", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "title", null: false
    t.string "source_branch", null: false
    t.string "target_branch", null: false
    t.text "description"
    t.uuid "user_id", null: false
    t.uuid "repository_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "closed_at"
    t.index ["repository_id"], name: "index_pull_requests_on_repository_id"
    t.index ["user_id"], name: "index_pull_requests_on_user_id"
  end

  create_table "repositories", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.string "slug", null: false
    t.string "description", limit: 350
    t.string "visibility", default: "private", null: false
    t.string "default_branch", default: "main", null: false
    t.datetime "archived_at"
    t.datetime "pushed_at"
    t.uuid "license_id"
    t.uuid "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["license_id"], name: "index_repositories_on_license_id"
    t.index ["user_id", "slug"], name: "index_repositories_on_user_id_and_slug", unique: true
    t.check_constraint "visibility::text = ANY (ARRAY['private'::character varying, 'public'::character varying]::text[])", name: "repositories_visibility_check"
  end

  create_table "sessions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "ip_address"
    t.string "user_agent"
    t.uuid "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "ssh_keys", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.string "fingerprint", null: false
    t.text "public_key", null: false
    t.uuid "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["fingerprint"], name: "index_ssh_keys_on_fingerprint", unique: true
    t.index ["user_id"], name: "index_ssh_keys_on_user_id"
  end

  create_table "task_agents", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "task_id", null: false
    t.uuid "account_agent_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_agent_id"], name: "index_task_agents_on_account_agent_id"
    t.index ["task_id", "account_agent_id"], name: "index_task_agents_on_task_id_and_account_agent_id", unique: true
  end

  create_table "task_comments", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.text "body", null: false
    t.uuid "task_id", null: false
    t.uuid "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["task_id"], name: "index_task_comments_on_task_id"
    t.index ["user_id"], name: "index_task_comments_on_user_id"
  end

  create_table "task_repositories", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "task_id", null: false
    t.uuid "repository_id", null: false
    t.index ["repository_id"], name: "index_task_repositories_on_repository_id"
    t.index ["task_id", "repository_id"], name: "index_task_repositories_on_task_id_and_repository_id", unique: true
  end

  create_table "tasks", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "title", null: false
    t.string "status", default: "to_do", null: false
    t.string "priority", default: "medium", null: false
    t.text "description", default: "", null: false
    t.string "assignee_type"
    t.uuid "assignee_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.uuid "user_id", null: false
    t.string "wizard_step"
    t.string "wizard_status"
    t.bigint "wizard_revision", default: 0, null: false
    t.index ["assignee_type", "assignee_id"], name: "index_tasks_on_assignee"
    t.index ["user_id", "status"], name: "index_tasks_on_user_id_and_status"
    t.index ["user_id", "updated_at"], name: "index_unfinished_tasks_by_owner", where: "((status)::text = 'created'::text)"
    t.check_constraint "priority::text = ANY (ARRAY['low'::character varying, 'medium'::character varying, 'high'::character varying, 'urgent'::character varying]::text[])", name: "tasks_priority_check"
    t.check_constraint "status::text = ANY (ARRAY['created'::character varying, 'to_do'::character varying, 'in_progress'::character varying, 'blocked'::character varying, 'completed'::character varying, 'canceled'::character varying]::text[])", name: "tasks_status_check"
    t.check_constraint "wizard_status IS NULL OR (wizard_status::text = ANY (ARRAY['to_do'::character varying, 'in_progress'::character varying, 'blocked'::character varying, 'completed'::character varying]::text[]))", name: "tasks_wizard_status_check"
    t.check_constraint "wizard_step IS NULL OR (wizard_step::text = ANY (ARRAY['repositories'::character varying, 'details'::character varying, 'classification'::character varying, 'assignee'::character varying]::text[]))", name: "tasks_wizard_step_check"
  end

  create_table "users", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "first_name", null: false
    t.string "last_name", null: false
    t.string "username", null: false
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.string "bio", limit: 160
    t.string "job_title"
    t.string "location", limit: 100
    t.string "time_zone"
    t.string "theme", default: "system", null: false
    t.string "profile_visibility", default: "public", null: false
    t.uuid "language_id", null: false
    t.uuid "country_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "zoom", default: "100", null: false
    t.index ["country_id"], name: "index_users_on_country_id"
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
    t.index ["language_id"], name: "index_users_on_language_id"
    t.index ["username"], name: "index_users_on_username", unique: true
    t.check_constraint "profile_visibility::text = ANY (ARRAY['public'::character varying, 'private'::character varying]::text[])", name: "users_profile_visibility_check"
    t.check_constraint "theme::text = ANY (ARRAY['system'::character varying, 'light'::character varying, 'dark'::character varying]::text[])", name: "users_theme_check"
    t.check_constraint "zoom::text = ANY (ARRAY['80'::character varying::text, '90'::character varying::text, '100'::character varying::text, '110'::character varying::text, '120'::character varying::text])", name: "users_zoom_check"
  end

  add_foreign_key "access_tokens", "users"
  add_foreign_key "account_agents", "agents"
  add_foreign_key "account_agents", "users"
  add_foreign_key "agent_runs", "pull_requests", on_delete: :nullify
  add_foreign_key "agent_runs", "repositories", on_delete: :nullify
  add_foreign_key "agent_runs", "tasks"
  add_foreign_key "label_repositories", "labels"
  add_foreign_key "label_repositories", "repositories"
  add_foreign_key "labelings", "labels"
  add_foreign_key "labels", "users"
  add_foreign_key "provider_credentials", "users"
  add_foreign_key "pull_request_comments", "pull_requests"
  add_foreign_key "pull_request_comments", "users"
  add_foreign_key "pull_requests", "repositories"
  add_foreign_key "pull_requests", "users"
  add_foreign_key "repositories", "licenses"
  add_foreign_key "repositories", "users"
  add_foreign_key "sessions", "users"
  add_foreign_key "ssh_keys", "users"
  add_foreign_key "task_agents", "account_agents", on_delete: :cascade
  add_foreign_key "task_agents", "tasks"
  add_foreign_key "task_comments", "tasks"
  add_foreign_key "task_comments", "users"
  add_foreign_key "task_repositories", "repositories"
  add_foreign_key "task_repositories", "tasks"
  add_foreign_key "tasks", "users"
  add_foreign_key "users", "countries"
  add_foreign_key "users", "languages"
end
