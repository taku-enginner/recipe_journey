# 引き継ぎメモ

## 今どこ

MVP は動いていて、本番に出ている。`https://recipe-journey.takakusagi.dev`（Cloudflare Tunnel 経由）。
RSpec は 173 examples パス（`js: true` の実ブラウザ分を含む）。

## 開発環境は2通り

- **devcontainer**（`.devcontainer/`）: Rails 公式イメージ（Ruby 4.0.6 / mise 管理）＋
  `chromedp/headless-shell` の chrome サービス。`bundle exec rspec` が実ブラウザ込みで全部通る。
  gem は名前付きボリューム `/bundle`。Kamal のデプロイはホスト側でやる（docker ソケットも SSH 鍵も渡していない）。
  **`claude` と `gh` も入れてある**（macOS では Go 製 CLI が証明書検証で塞がれるが、ここでは動く）。
  **ホストの `~/.claude` / `~/.claude.json` は絶対にマウントしない** — 両側の Claude Code が
  同じファイルを rename で書き合って設定が飛ぶ（一度やらかした）。共有するのは記憶ディレクトリだけ
- **ホスト直**: mise の Ruby 4.0.6 ＋ `bin/test-browser up`

`spec/support/capybara.rb` が `CHROME_URL` の到達性で自動的に切り替わるので、
テストコードはどちらでも同じ。

## 環境の癖（これを知らないと詰まる）

- コマンドは全部 `mise exec --` 前置。素だと rbenv の Ruby 3.3.0 を拾う（正解は 4.0.6）
- `docker` は `/opt/homebrew/Cellar/docker/29.7.1/bin/docker`（brew link されていない）
  ＋ `DOCKER_HOST=unix://$HOME/.config/colima/default/docker.sock`
- sandbox で通らないのでユーザーに依頼するもの: `bundle install` / `git` / `rm` /
  `.kamal/secrets` などの `secrets`・`credentials` を含むパス / `~/.ssh` の読み取り /
  `kamal` コマンド全般（SSH 鍵を読めないため）
- 外部 URL は許可ホストのみ（`takakusagi.dev` は入っていないので私からは到達不可）

## 構成

Rails 8.1.3.1 / Ruby 4.0.6 / MySQL 8.4（trilogy）/ Tailwind v4 / Hotwire / RSpec
デプロイ: Kamal 2 → 自宅 Debian（x86_64）、リモートビルド、Cloudflare Tunnel で公開

- `deploy.yml` は全部埋まっている（サーバ `debian`、SSH ユーザー `tak`、8080/8443 を 127.0.0.1 に bind）
- 80 はホストの Apache が使っているので避けた
- Rails credentials は使わない。`SECRET_KEY_BASE` は `.kamal/secrets`

## R2 への画像移行（完了）

本番の Active Storage は `:r2`。`kamal console` から `create_and_upload!` して
R2 に置けること・公開 URL が返ることを確認済み。

- `config/initializers/active_storage_r2.rb` で公開 URL を `recipe-img.takakusagi.dev` に差し替え
  （`ActiveSupport.on_load(:active_storage_blob)` で当てる。`to_prepare` では定数が未定義で落ちる）
- R2 は MD5 チェックサムに非対応なので `storage.yml` で `when_required` にしている
- **既存の写真は移行不要。** ブロブごとに `service_name` を持つので、切り替え前のものは
  `local`（Debian のボリューム）から出続ける。`ActiveStorage::Blob.group(:service_name).count` で見える
- `.kamal/secrets` に `R2_ACCESS_KEY_ID` / `R2_SECRET_ACCESS_KEY`

## MySQL への移行（開発は完了 / 本番は未反映）

schema.rb にテーブル・カラムのコメントを入れたかったのが発端。SQLite は DB ネイティブの
コメントを持てないので、DB ごと MySQL 8.4 に移した。コメントはマイグレーション
（`db/migrate/20260809000000_add_schema_comments.rb`）で入れ、schema.rb には `comment:` として出る。

**開発環境は完了。** rspec 173 examples パス（実ブラウザ込み）。

- 開発の MySQL は2通り。devcontainer は compose の `mysql` サービス、
  ホスト直は `bin/dev-db up`。どちらも `mysql:8.4` で本番と同じ
- 接続先は環境変数（`DB_HOST` / `DB_PASSWORD` ほか）。既定はホスト直向けの `127.0.0.1`
- **schema.rb を MySQL に load してはいけない時期があった。** SQLite 由来の schema.rb は
  外部キーが `t.integer` で、MySQL の `bigint` 主キーと型が合わず `add_foreign_key` で落ちる。
  マイグレーションから作り直して dump し直した。今の schema.rb は `bigint` なので問題ない
- **`libssl-dev` が要る**（本番 Dockerfile のビルド段）。trilogy のネイティブ拡張が
  openssl のヘッダを使う。無いと `openssl/err.h: No such file or directory` で落ちる
- devcontainer の `ENV PATH` に `~/.local/bin` を足した。shims だけだと shim が呼ぶ
  mise 本体が見つからず、`docker compose exec rails-app bundle install` が
  "No such file or directory - mise" で落ちていた

**本番はまだ。** 受け皿と手順は用意済みで、実行が残っている。

- `config/deploy.yml` に `mysql:8.4` の accessory。`config/mysql/init.sql` が
  cache / queue / cable の3スキーマを作る
- `.kamal/secrets` に `MYSQL_ROOT_PASSWORD` と、同じ値の `DB_PASSWORD` を足すこと（未実施）
- データ移行は `bin/rails sqlite:to_mysql`（`lib/tasks/sqlite_to_mysql.rake`）。
  手元の development.sqlite3 で実動作を確認済み（ID・日本語・マイクロ秒が保たれ、
  件数一致・孤児レコード0）。本番では `kamal app exec` から叩く
- 画像は移さなくてよい。blob ごとに `service_name` を持つので R2 / local のまま出続ける
- 移行が済んだら `Gemfile` の `sqlite3`、Dockerfile 2つの `sqlite3`、
  `lib/tasks/sqlite_to_mysql.rake` を消してよい（移行専用に残してある）

## 未完了

1. **MySQL 本番反映**（上記）。`.kamal/secrets` 追記 → `kamal setup` → データ移行
2. **Cloudflare Access（決定14）**。今は URL を知っていれば誰でも開ける
3. **デザイン更新版の本番反映**。下記の改訂を当てたが `kamal deploy` はまだ
4. Phase 3（後述）

## デザイン適用（完了）

Claude Design プロジェクト `da2c3979-4d81-4837-92ad-2113cc4af48c` の
`tailwind/recipe-journey.html` を全画面に当てた。**改訂が入るので MCP（DesignSync）で
`get_file` して差分を見る。** ローカルの `recipe-journey.html` は初版のままなので信用しない。

改訂で入ったもの:

- タップ領域を 44px 以上に（負のマージンで見た目の位置は保つ）
- 総数未入力の本は、詳細画面の `<details>` でインラインに総品数を入れる
- 記録カードは ✎ の編集ボタンだけ。**削除は記録の編集画面に移した**

TURN 4 の要点: 分母未入力の本は達成率を出さず、作った品数ぶんだけマスを埋める。
総数を後から入れても埋まったマスは変わらず空マスが足されるだけ（数字が下がらない）。

派生した変更:

- 完全制覇は `GET /recipe_books/:id/completion` の全画面演出にした。
  記録して**制覇した瞬間だけ**そこへリダイレクトする（制覇済みの本に足しても繰り返さない）
- 統計は `RecipeBook#dishes_count` / `average_rating` / `journey_range` / `journey_months`
- `_progress.html.erb` は詳細のヘッダーに畳んだので未使用。消していい

## 実ブラウザテスト（解決済み）

`bin/test-browser up` でコンテナのブラウザを立て、CDP で繋ぐ。173 examples 全部パスする。
sandbox 内からでも動く。詳細は README の「実ブラウザテスト」。

判明したこと:

- macOS の Chromium は Mach サービス名の登録と Unix ソケットの作成が必要で、
  sandbox 下では ProcessSingleton の生成に失敗して自ら abort する。フラグでは回避不可
- `driven_by :cuprite` は `Capybara.register_driver(:cuprite)` を上書きする。
  設定は `driven_by` の引数で渡す（放置すると 1400x1400 になり、`max-w-md` のせいで
  カルーセルが 8px しかスクロールできず、テストが空振りする）
- `Capybara.server_host = "0.0.0.0"` は死活確認の宛先にも使われて固まる。
  バインド先だけ差し替える（`register_server`）

## 決定事項（設計判断の要点）

1. 実用第一。判断基準は「明日も自分が開くか」
2. 遅延登録。レシピは名前だけ。一括入力も OCR もしない
3. 作成済みは状態カラムではなく `cooking_records` の有無から導出
5. Rails 標準の認証。`CookingRecord.user_id` は持たない
6. 記録の必須は作った日と評価のみ。写真・感想は任意
10. 達成率の分母は自己申告の `total_recipes_count`。未入力なら達成率を出さず、
    登録済みレシピ数へのフォールバックはしない（積むほど率が下がるため）
11. 継続指標（連続日数）は持たない
12. Debian は 17〜22時のみ稼働の想定（現状は常時稼働）
13. Cloudflare Tunnel で公開。Tailscale は管理 SSH のみ
14. Cloudflare Access を被せる（**未実施**）
17. RSpec で要所だけ。カバレッジ目標なし

## Phase 3 の構想（未着手）

レシピ本の共有をコピー方式で行う。`BookTemplate` / `TemplateRecipe` を足し、取り込み時に
自分の下へ複製する（既存モデルは変更しない）。テンプレートはオーナーのみ編集可。
共有される文言は手動承認フロー（将来 AI 判定）＋構造的制約（URL 禁止・長さ上限）。
更新の反映は追加のみ通知する案があるが、改名で重複する問題があり未解決。
由来 (`template_recipe_id`) を持たせれば解けるが、達成率の分母の扱いも一緒に決める必要がある。
