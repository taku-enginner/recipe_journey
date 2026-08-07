# 引き継ぎメモ

## 今どこ

MVP は動いていて、本番に出ている。`https://recipe-journey.takakusagi.dev`（Cloudflare Tunnel 経由）。
RSpec は 162 examples パス（`js: true` の7件を除く）。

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

### 2. デザイン適用（残り5画面）

Claude Design プロジェクト `da2c3979-4d81-4837-92ad-2113cc4af48c` の TURN 2＋4 を実装中。
ローカルに `recipe-journey.html`（TURN 2 の全画面マークアップ）がある。

- 済: テーマ・レイアウト・ホーム・記録フロー
- **残: レシピ本一覧(2c) / レシピ本詳細(2d) / レシピ詳細(2e) / 完全制覇モーダル(2f) /
  ログイン(2g) / 総数入力の導線(4b・4c)**

TURN 4 の要点: 分母未入力の本は達成率を出さず、作った品数ぶんだけマスを埋める。
総数を後から入れても埋まったマスは変わらず空マスが足されるだけ（数字が下がらない）。

### 3. 実ブラウザテストが動かない

`spec/system/javascript_behavior_spec.rb`（7件）が全滅。1件40秒でタイムアウトしており、
**Cuprite がブラウザを起動できていない**と見ている。Playwright MCP も同様に失敗した。
sandbox がブラウザの起動またはソケットを止めている可能性。

- `spec/support/capybara.rb` は既定 `rack_test`、`js: true` だけ `:cuprite`
- ブラウザは Playwright が入れた Chrome for Testing を借りる想定（起動自体は手動で確認済み）
- **素のシェルなら動く可能性があるので、そこで試す価値がある**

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
