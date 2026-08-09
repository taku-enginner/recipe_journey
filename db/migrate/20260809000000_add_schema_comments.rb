# SQLite の頃は DB にコメントを持てず db/schema_comments.yml ＋ SchemaDumper 拡張で
# 代用していた。MySQL は COMMENT を持てるので、その内容をここに移した。
# 以後カラムを足すときは、マイグレーションで comment: を添えれば schema.rb にも出る。
class AddSchemaComments < ActiveRecord::Migration[8.1]
  TABLE_COMMENTS = {
    users: "ログインアカウント",
    sessions: "ログインセッション",
    recipe_books: "ユーザーが持つ料理本",
    recipes: "本に載る料理1品",
    cooking_records: "作るたびに1件の記録",
    tags: "ユーザーごとのタグ",
    recipe_tags: "レシピとタグの中間表",
    favorites: "レシピのお気に入り",
    active_storage_attachments: "添付とレコードの紐付け",
    active_storage_blobs: "添付ファイルの実体",
    active_storage_variant_records: "変換済み画像の記録"
  }.freeze

  COLUMN_COMMENTS = {
    users: {
      email_address: "ログイン用メール",
      password_digest: "パスワードのハッシュ",
      created_at: "作成日時",
      updated_at: "更新日時"
    },
    sessions: {
      ip_address: "ログイン元IP",
      user_agent: "ログイン元ブラウザ",
      user_id: "セッションの持ち主",
      created_at: "作成日時",
      updated_at: "更新日時"
    },
    recipe_books: {
      author: "著者名",
      title: "本のタイトル",
      total_recipes_count: "収録数。進捗の分母",
      user_id: "所有ユーザー",
      created_at: "作成日時",
      updated_at: "更新日時"
    },
    recipes: {
      name: "料理名",
      recipe_book_id: "収録元のレシピ本",
      created_at: "作成日時",
      updated_at: "更新日時"
    },
    cooking_records: {
      comment: "感想メモ",
      cooked_at: "作った日。未来は不可",
      rating: "5段階評価(1..5)",
      recipe_id: "作ったレシピ",
      created_at: "作成日時",
      updated_at: "更新日時"
    },
    tags: {
      name: "タグ名。同一人で一意",
      user_id: "タグの持ち主",
      created_at: "作成日時",
      updated_at: "更新日時"
    },
    recipe_tags: {
      recipe_id: "対象のレシピ",
      tag_id: "付けたタグ",
      created_at: "作成日時",
      updated_at: "更新日時"
    },
    favorites: {
      recipe_id: "対象のレシピ",
      user_id: "登録したユーザー",
      created_at: "作成日時",
      updated_at: "更新日時"
    },
    active_storage_attachments: {
      blob_id: "実体ファイル",
      name: "添付名",
      record_id: "添付先レコードのID",
      record_type: "添付先のクラス名",
      created_at: "作成日時"
    },
    active_storage_blobs: {
      byte_size: "ファイルサイズ",
      checksum: "内容のダイジェスト",
      content_type: "MIMEタイプ",
      filename: "元のファイル名",
      key: "ストレージ上のキー",
      metadata: "幅・高さなどの情報",
      service_name: "保存先サービス名",
      created_at: "作成日時"
    },
    active_storage_variant_records: {
      blob_id: "変換元のファイル",
      variation_digest: "変換内容のダイジェスト"
    }
  }.freeze

  def up
    TABLE_COMMENTS.each do |table, comment|
      change_table_comment table, from: nil, to: comment
    end

    COLUMN_COMMENTS.each do |table, columns|
      columns.each do |column, comment|
        change_column_comment table, column, from: nil, to: comment
      end
    end
  end

  def down
    TABLE_COMMENTS.each_key do |table|
      change_table_comment table, from: TABLE_COMMENTS[table], to: nil
    end

    COLUMN_COMMENTS.each do |table, columns|
      columns.each do |column, comment|
        change_column_comment table, column, from: comment, to: nil
      end
    end
  end
end
