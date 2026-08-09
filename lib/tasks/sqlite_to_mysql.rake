# SQLite から MySQL への一度きりのデータ移行。
#
#   bin/rails sqlite:to_mysql                        （storage/production.sqlite3 から）
#   bin/rails sqlite:to_mysql SQLITE_PATH=path/to.db
#
# 移行が済んだら、このファイルと Gemfile の sqlite3、Dockerfile の sqlite3 を消してよい。
#
# 画像の実体は移さない。Active Storage は blob ごとに service_name を持つので、
# レコードさえ移れば旧 local 保存分もそのまま配信され続ける。
namespace :sqlite do
  # 親から先に入れる。FOREIGN_KEY_CHECKS は切るが、読んで分かる順にしておく
  TABLES = %w[
    users
    sessions
    recipe_books
    recipes
    cooking_records
    tags
    recipe_tags
    favorites
    active_storage_blobs
    active_storage_attachments
    active_storage_variant_records
  ].freeze

  BATCH_SIZE = 500

  desc "SQLite の全データを現在の DB（MySQL）へ移す"
  task to_mysql: :environment do
    path = ENV.fetch("SQLITE_PATH", "storage/production.sqlite3")
    abort "SQLite が見つからない: #{path}" unless File.exist?(path)

    target = ActiveRecord::Base.connection
    abort "移行先が MySQL ではない（#{target.adapter_name}）" unless target.adapter_name.match?(/mysql|trilogy/i)

    # 移行先に既にデータがあると ID が衝突するので、先に止める
    existing = TABLES.select { |t| target.table_exists?(t) && target.select_value("SELECT COUNT(*) FROM #{t}").positive? }
    if existing.any? && ENV["FORCE"].blank?
      abort "移行先に既にデータがある: #{existing.join(', ')}\n" \
            "消してから流し直すなら FORCE=1 を付ける（対象テーブルを空にしてから入れる）"
    end

    source = source_connection(path)
    counts = {}

    target.transaction do
      target.execute("SET FOREIGN_KEY_CHECKS = 0")

      TABLES.each do |table|
        unless source.table_exists?(table)
          puts "  #{table}: 移行元に無いので飛ばす"
          next
        end

        target.execute("DELETE FROM #{table}") if ENV["FORCE"].present?

        columns = source.columns(table).map(&:name) & target.columns(table).map(&:name)
        moved = copy_table(source, target, table, columns)
        counts[table] = moved
        puts "  #{table}: #{moved} 件"
      end

      target.execute("SET FOREIGN_KEY_CHECKS = 1")
    end

    verify(source, target, counts)
  end

  # 移行元は別コネクション。ActiveRecord::Base の接続は移行先のまま触らない
  def source_connection(path)
    klass = Class.new(ActiveRecord::Base) do
      def self.name = "SqliteSource"
    end
    klass.establish_connection(adapter: "sqlite3", database: path)
    klass.connection
  end

  # SQLite の boolean は 0/1、datetime は文字列で返る。
  # 移行先の型に合わせるのは Active Record の型変換に任せる
  def copy_table(source, target, table, columns)
    quoted = columns.map { |c| target.quote_column_name(c) }.join(", ")
    types = target.columns(table).index_by(&:name)
    moved = 0
    offset = 0

    loop do
      rows = source.select_all(
        "SELECT #{columns.join(', ')} FROM #{table} ORDER BY rowid LIMIT #{BATCH_SIZE} OFFSET #{offset}"
      ).to_a
      break if rows.empty?

      values = rows.map do |row|
        inner = columns.map { |c| target.quote(cast(row[c], types[c])) }.join(", ")
        "(#{inner})"
      end.join(", ")

      target.execute("INSERT INTO #{table} (#{quoted}) VALUES #{values}")
      moved += rows.size
      offset += BATCH_SIZE
    end

    moved
  end

  def cast(value, column)
    return nil if value.nil?
    return value unless column

    case column.type
    when :boolean then ActiveModel::Type::Boolean.new.cast(value)
    when :datetime then value.is_a?(String) ? Time.zone.parse(value) : value
    when :date then value.is_a?(String) ? Date.parse(value) : value
    else value
    end
  end

  # 入れた件数と移行元の件数が合うかを最後に照合する
  def verify(source, target, counts)
    puts "\n== 件数の照合 =="
    mismatched = []

    counts.each do |table, moved|
      from = source.select_value("SELECT COUNT(*) FROM #{table}").to_i
      to = target.select_value("SELECT COUNT(*) FROM #{table}").to_i
      ok = (from == to && to == moved)
      mismatched << table unless ok
      puts "  #{ok ? 'OK  ' : 'NG  '} #{table}: 移行元 #{from} / 移行先 #{to}"
    end

    if mismatched.any?
      abort "\n件数が合わないテーブルがある: #{mismatched.join(', ')}"
    else
      puts "\n全テーブルで件数が一致した"
    end
  end
end
