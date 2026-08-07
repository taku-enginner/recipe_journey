# 引き継ぎメモ

## 今どこ

MVP は動いていて、本番に出ている。`https://recipe-journey.takakusagi.dev`（Cloudflare Tunnel 経由）。
RSpec は 162 examples パス（`js: true` の7件を除く）。

## 開発環境は2通り

- **devcontainer**（`.devcontainer/`）: Rails 公式イメージ（Ruby 4.0.6 / mise 管理）＋
  `chromedp/headless-shell` の chrome サービス。`bundle exec rspec` が実ブラウザ込みで全部通る。
  gem は名前付きボリューム `/bundle`。Kamal のデプロイはホスト側でやる（docker ソケットも SSH 鍵も渡していない）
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

Rails 8.1.3.1 / Ruby 4.0.6 / SQLite / Tailwind v4 / Hotwire / RSpec
デプロイ: Kamal 2 → 自宅 Debian（x86_64）、リモートビルド、Cloudflare Tunnel で公開

- `deploy.yml` は全部埋まっている（サーバ `debian`、SSH ユーザー `tak`、8080/8443 を 127.0.0.1 に bind）
- 80 はホストの Apache が使っているので避けた
- Rails credentials は使わない。`SECRET_KEY_BASE` は `.kamal/secrets`

## 未完了

### 1. R2 への画像移行（コード完成、デプロイ未）

- `aws-sdk-s3` 追加、`storage.yml` に `r2`、production を `:r2` に、variant 定義済み
- `config/initializers/active_storage_r2.rb` で公開 URL を `recipe-img.takakusagi.dev` に差し替え
  （`ActiveSupport.on_load(:active_storage_blob)` で当てる。`to_prepare` では定数が未定義で落ちる）
- **残: カスタムドメインが Active か確認 → デプロイ → 実機で写真アップロード**
- `.kamal/secrets` に `R2_ACCESS_KEY_ID` / `R2_SECRET_ACCESS_KEY` は追記済み

### 2. デザイン適用（完了）

Claude Design プロジェクト `da2c3979-4d81-4837-92ad-2113cc4af48c` の TURN 2＋4 を全画面に当てた。
元マークアップは `recipe-journey.html`。

TURN 4 の要点: 分母未入力の本は達成率を出さず、作った品数ぶんだけマスを埋める。
総数を後から入れても埋まったマスは変わらず空マスが足されるだけ（数字が下がらない）。

派生した変更:

- 完全制覇は `GET /recipe_books/:id/completion` の全画面演出にした。
  記録して**制覇した瞬間だけ**そこへリダイレクトする（制覇済みの本に足しても繰り返さない）
- 統計は `RecipeBook#dishes_count` / `average_rating` / `journey_range` / `journey_months`
- `_progress.html.erb` は詳細のヘッダーに畳んだので未使用。消していい

### 3. 実ブラウザテスト（解決済み）

`bin/test-browser up` でコンテナのブラウザを立て、CDP で繋ぐ。169 examples 全部パスする。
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
