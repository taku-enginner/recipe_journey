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

ActiveRecord::Schema[8.1].define(version: 2026_08_09_120000) do
  create_table "active_storage_attachments", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", comment: "添付とレコードの紐付け", force: :cascade do |t|
    t.bigint "blob_id", null: false, comment: "実体ファイル"
    t.datetime "created_at", null: false, comment: "作成日時"
    t.string "name", null: false, comment: "添付名"
    t.bigint "record_id", null: false, comment: "添付先レコードのID"
    t.string "record_type", null: false, comment: "添付先のクラス名"
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", comment: "添付ファイルの実体", force: :cascade do |t|
    t.bigint "byte_size", null: false, comment: "ファイルサイズ"
    t.string "checksum", comment: "内容のダイジェスト"
    t.string "content_type", comment: "MIMEタイプ"
    t.datetime "created_at", null: false, comment: "作成日時"
    t.string "filename", null: false, comment: "元のファイル名"
    t.string "key", null: false, comment: "ストレージ上のキー"
    t.text "metadata", comment: "幅・高さなどの情報"
    t.string "service_name", null: false, comment: "保存先サービス名"
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", comment: "変換済み画像の記録", force: :cascade do |t|
    t.bigint "blob_id", null: false, comment: "変換元のファイル"
    t.string "variation_digest", null: false, comment: "変換内容のダイジェスト"
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "cooking_records", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", comment: "作るたびに1件の記録", force: :cascade do |t|
    t.text "comment", comment: "感想メモ"
    t.date "cooked_at", null: false, comment: "作った日。未来は不可"
    t.datetime "created_at", null: false, comment: "作成日時"
    t.integer "rating", null: false, comment: "5段階評価(1..5)"
    t.bigint "recipe_id", null: false, comment: "作ったレシピ"
    t.datetime "updated_at", null: false, comment: "更新日時"
    t.index ["cooked_at"], name: "index_cooking_records_on_cooked_at"
    t.index ["recipe_id"], name: "index_cooking_records_on_recipe_id"
  end

  create_table "favorites", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", comment: "レシピのお気に入り", force: :cascade do |t|
    t.datetime "created_at", null: false, comment: "作成日時"
    t.bigint "recipe_id", null: false, comment: "対象のレシピ"
    t.datetime "updated_at", null: false, comment: "更新日時"
    t.bigint "user_id", null: false, comment: "登録したユーザー"
    t.index ["recipe_id"], name: "index_favorites_on_recipe_id"
    t.index ["user_id", "recipe_id"], name: "index_favorites_on_user_id_and_recipe_id", unique: true
    t.index ["user_id"], name: "index_favorites_on_user_id"
  end

  create_table "recipe_books", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", comment: "ユーザーが持つ料理本", force: :cascade do |t|
    t.string "author", comment: "著者名"
    t.datetime "created_at", null: false, comment: "作成日時"
    t.string "title", null: false, comment: "本のタイトル"
    t.integer "total_recipes_count", comment: "収録数。進捗の分母"
    t.datetime "updated_at", null: false, comment: "更新日時"
    t.bigint "user_id", null: false, comment: "所有ユーザー"
    t.index ["user_id"], name: "index_recipe_books_on_user_id"
  end

  create_table "recipe_tags", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", comment: "レシピとタグの中間表", force: :cascade do |t|
    t.datetime "created_at", null: false, comment: "作成日時"
    t.bigint "recipe_id", null: false, comment: "対象のレシピ"
    t.bigint "tag_id", null: false, comment: "付けたタグ"
    t.datetime "updated_at", null: false, comment: "更新日時"
    t.index ["recipe_id", "tag_id"], name: "index_recipe_tags_on_recipe_id_and_tag_id", unique: true
    t.index ["recipe_id"], name: "index_recipe_tags_on_recipe_id"
    t.index ["tag_id"], name: "index_recipe_tags_on_tag_id"
  end

  create_table "recipes", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", comment: "本に載る料理1品", force: :cascade do |t|
    t.boolean "bookmarked", default: false, null: false, comment: "つくりたい印。まだ作っていない品にだけ意味がある"
    t.datetime "created_at", null: false, comment: "作成日時"
    t.string "name", null: false, comment: "料理名"
    t.bigint "recipe_book_id", null: false, comment: "収録元のレシピ本"
    t.datetime "updated_at", null: false, comment: "更新日時"
    t.index ["recipe_book_id", "bookmarked"], name: "index_recipes_on_recipe_book_id_and_bookmarked"
    t.index ["recipe_book_id"], name: "index_recipes_on_recipe_book_id"
  end

  create_table "sessions", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", comment: "ログインセッション", force: :cascade do |t|
    t.datetime "created_at", null: false, comment: "作成日時"
    t.string "ip_address", comment: "ログイン元IP"
    t.datetime "updated_at", null: false, comment: "更新日時"
    t.string "user_agent", comment: "ログイン元ブラウザ"
    t.bigint "user_id", null: false, comment: "セッションの持ち主"
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "tags", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", comment: "ユーザーごとのタグ", force: :cascade do |t|
    t.datetime "created_at", null: false, comment: "作成日時"
    t.string "name", null: false, comment: "タグ名。同一人で一意"
    t.datetime "updated_at", null: false, comment: "更新日時"
    t.bigint "user_id", null: false, comment: "タグの持ち主"
    t.index ["user_id", "name"], name: "index_tags_on_user_id_and_name", unique: true
    t.index ["user_id"], name: "index_tags_on_user_id"
  end

  create_table "users", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", comment: "ログインアカウント", force: :cascade do |t|
    t.datetime "created_at", null: false, comment: "作成日時"
    t.string "email_address", null: false, comment: "ログイン用メール"
    t.string "password_digest", null: false, comment: "パスワードのハッシュ"
    t.datetime "updated_at", null: false, comment: "更新日時"
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "cooking_records", "recipes"
  add_foreign_key "favorites", "recipes"
  add_foreign_key "favorites", "users"
  add_foreign_key "recipe_books", "users"
  add_foreign_key "recipe_tags", "recipes"
  add_foreign_key "recipe_tags", "tags"
  add_foreign_key "recipes", "recipe_books"
  add_foreign_key "sessions", "users"
  add_foreign_key "tags", "users"
end
