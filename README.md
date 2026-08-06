# レシピジャーニー

レシピ本で旅をする。

買ったレシピ本を最後まで楽しみ尽くすためのアプリ。レシピを探すためではなく、
一冊の本の中の「まだ作っていない料理」を減らしていくことを価値にしている。

## 構成

| 項目 | 技術 |
|------|------|
| フレームワーク | Rails 8.1（Hotwire / importmap） |
| Ruby | 4.0.6（mise で管理） |
| DB | SQLite |
| CSS | Tailwind CSS v4 |
| 画像 | Active Storage（local disk） |
| 認証 | Rails 標準の authentication generator |
| テスト | RSpec + factory_bot + Capybara |
| デプロイ | Kamal 2 + Cloudflare Tunnel |

Rails credentials は使わない。本番の `SECRET_KEY_BASE` は環境変数で渡す。

## セットアップ

```
bundle install
bin/rails db:prepare
```

`db:prepare` で開発用ユーザー `dev@example.com` / `password` が作られる。

## ローカルでの確認

### 開発サーバ

```
bin/dev
```

### テスト

```
bundle exec rspec
```

system spec は `rack_test` で動かしている（詳細は `spec/support/capybara.rb`）。
実ブラウザで確認したい場合は同ファイルの `driven_by` を差し替える。

### 画面を手早く確認する

シードだけではデータが空なので、達成率や履歴の見た目を確認するには数件入れる。

```
bin/rails console
```

```ruby
user = User.first
book = user.recipe_books.create!(title: "至高のパスタ", author: "リュウジ", total_recipes_count: 4)
carbonara = book.recipes.create!(name: "カルボナーラ")
book.recipes.create!(name: "ペペロンチーノ")
carbonara.cooking_records.create!(cooked_at: Date.current, rating: 4, comment: "少し塩味が強かった")

book.achievement_rate   # => 25
```

### Docker で本番相当を確認

イメージをビルドして起動する。

```
docker build -t recipe_journey:dev .
docker run -d --name rj_test -e SECRET_KEY_BASE=$(openssl rand -hex 64) -p 3300:80 recipe_journey:dev
curl -s -o /dev/null -w '%{http_code}\n' http://localhost:3300/up
```

`/up` が 200 を返せば起動している。本番イメージでユーザーを作るには環境変数を渡す。

```
docker exec -e SEED_USER_EMAIL=you@example.com -e SEED_USER_PASSWORD=xxxx rj_test bin/rails db:seed
```

環境変数を渡さない場合、`db:seed` はユーザーを作らずスキップする。

### 外部からの到達を確認

Cloudflare の Quick Tunnel で一時的な URL を発行する。

```
cloudflared tunnel --url http://localhost:3000
```

認証なしで公開されるので、確認が済んだらすぐ止める。詳細は
`config/cloudflared/README.md`。

## この環境でハマる点

macOS + mise + colima の構成で踏んだもの。

- **rbenv と mise が競合する。** `ruby -v` が 3.3.0 を返す場合、mise の Ruby が
  PATH に入っていない。`mise exec -- bin/rails ...` と前置するか、
  `~/.local/share/mise/shims` を PATH の先頭に置く
- **`docker` が brew link されていない場合**、`/opt/homebrew/Cellar/docker/*/bin/docker`
  を直接叩く
- **colima のソケットが自動で見つからない場合**、
  `export DOCKER_HOST="unix://$HOME/.config/colima/default/docker.sock"`
- **`docker build --progress` は使えない**（この Docker のバージョンでは未対応）

## デプロイ

`config/deploy.yml` の `TODO-` を埋めてから。

```
kamal setup      # 初回
kamal deploy
kamal migrate
```

構成は Cloudflare Tunnel → kamal-proxy(80) → app。ポートは1つも公開しない。
TLS は Cloudflare が終端するので `proxy.ssl` は false。
SQLite の DB と Active Storage の画像はどちらも `storage/` に入るため、
ボリューム1つで両方永続化できる。
