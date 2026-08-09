# レシピジャーニー

レシピ本で旅をする。

買ったレシピ本を最後まで楽しみ尽くすためのアプリ。レシピを探すためではなく、
一冊の本の中の「まだ作っていない料理」を減らしていくことを価値にしている。

## 構成

| 項目 | 技術 |
|------|------|
| フレームワーク | Rails 8.1（Hotwire / importmap） |
| Ruby | 4.0.6（mise で管理） |
| DB | MySQL 8.4（ドライバは trilogy） |
| CSS | Tailwind CSS v4 |
| 画像 | Active Storage（開発は local disk、本番は Cloudflare R2） |
| 認証 | Rails 標準の authentication generator |
| テスト | RSpec + factory_bot + Capybara |
| デプロイ | Kamal 2 + Cloudflare Tunnel |

Rails credentials は使わない。本番の `SECRET_KEY_BASE` は環境変数で渡す。

## セットアップ

開発環境は2通りある。**devcontainer なら Ruby も libvips もブラウザも要らない。**
ホストで直接動かす場合は mise の Ruby 4.0.6 が必要。

### devcontainer

VS Code で開いて「Reopen in Container」。または CLI で:

```
devcontainer up --workspace-folder .
```

作成時に `bin/setup --skip-server` が走って gem とDBが揃う。中でやることは同じ:

```
bin/dev                 # 起動方法は「手動で触る」を見る
bundle exec rspec       # 実ブラウザテストも含めて全部通る
```

`js: true` の system spec は compose の `chrome` サービス（`chromedp/headless-shell`）に
CDP で繋ぐので、追加の手当ては要らない。gem は名前付きボリュームに入るのでコンテナを
作り直しても消えない。

**Kamal のデプロイはホスト側でやる。** コンテナに docker ソケットも SSH 鍵も渡していない。

### コンテナの中の Claude Code

`claude` と `gh` を入れてある。**macOS では Go 製の CLI が証明書検証で塞がれて
`gh` も `docker manifest` も動かないが、Linux のここでは動く。**

共有しているのは**記憶だけ**。`~/.claude/projects/-Users-taku-myapp-recipe-journey/memory`
をコンテナ側の対応する位置にマウントしている。**ホストの `~/.claude` や `~/.claude.json` は
マウントしない。** 両側の Claude Code が同じ設定ファイルを rename で書き合って壊れるため
（一度壊して `~/.claude/backups/` から戻した）。

そのぶん、コンテナ側では次が必要になる:

- **ログインは1回だけ**（`claude` を起動して認証）。名前付きボリュームに残るので作り直しても消えない
- **MCP はリポジトリの `.mcp.json`**（notion と context7）。初回は `claude` の中で承認する
- context7 の API キーは `.devcontainer/.env` に `CONTEXT7_API_KEY=...` と書く（`.env*` は gitignore 済み）
- **gh も1回 `gh auth login`**（ホストは macOS の keychain なので共有できない）
- playwright の MCP は入れていない。ブラウザは `chrome` サービスがいるが、
  Chrome の DevTools が Host ヘッダを検査するのでサービス名では繋げない

初回に **ホスト側の記憶ディレクトリが無いと root 所有で作られる**ので、先に作っておく:

```
mkdir -p ~/.claude/projects/-Users-taku-myapp-recipe-journey/memory
```

### ホストで直接

MySQL はコンテナで動かす（`bin/dev-db` が面倒を見る）。

```
bin/dev-db up
bundle install
bin/rails db:prepare
```

`db:prepare` で開発用ユーザー `dev@example.com` / `password` が作られる。

`bin/dev-db` は `up` / `down` / `status` / `logs` / `cli` を取る。データは名前付きボリューム
`rj_mysql_data` に残るのでコンテナを消しても消えない。devcontainer の中では compose の
`mysql` サービスが同じ役目をするので不要。

## ローカルでの確認

### 手動で触る

ホストで動かす場合:

```
bin/dev
```

→ **http://localhost:3000**

devcontainer の場合。VS Code のターミナルなら同じく `bin/dev` で、3000 番は自動で
転送される（ポートのビューに出る）。CLI や素の compose なら:

```
docker compose -f .devcontainer/compose.yaml exec rails-app bin/dev
```

→ **http://localhost:3100**（コンテナの 3000 を publish している。
このマシンは 3000 が別アプリで埋まっているため既定を 3100 にしてある。
変えるなら `DEV_PORT=3200 docker compose -f .devcontainer/compose.yaml up -d`）

ログインは `dev@example.com` / `password`（`db:prepare` の seed で作られる）。

`bin/dev` は **TTY のあるターミナルで動かす**。`docker compose exec -T`（TTY なし）だと
tailwind の watch が即終了して、foreman がまとめて落としてしまう。

### テスト

```
bundle exec rspec
```

system spec は既定で `rack_test`。JavaScript の挙動を見る `js: true` のものだけ実ブラウザで動く。

### 実ブラウザテスト

ブラウザはコンテナで動かす。macOS で直接起動すると Chromium が Mach ポートを
登録できず ProcessSingleton の生成に失敗するため（後述）。

devcontainer の中なら compose の `chrome` サービスがいるので何も要らない。
ホストで開発するときだけ立てる:

```
bin/test-browser up      # CDP を 9222 で公開して待ち受ける
bundle exec rspec spec/system/javascript_behavior_spec.rb
bin/test-browser down
```

コンテナが動いていなければローカルの Chrome を起動しにいくので、`up` を忘れても
落ちるだけで壊れない。ブラウザの中からホストの Puma に届く必要があるので、
コンテナ利用時だけ Puma を `0.0.0.0:3999` で待ち受け、`host.docker.internal` 経由で見せている。

`HEADED=1` を付けるとローカル Chrome を画面付きで起動する（コンテナ未起動時のみ）。

見た目を確認するときは CSS を先にビルドする。`bin/dev` が動いていれば自動だが、
テストだけ流す場合は古い CSS のまま描画されて別物になる。

```
bin/rails tailwindcss:build
```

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

イメージをビルドして起動する。DB は devcontainer の `mysql` サービスに相乗りするので、
同じネットワークに入れる。R2 は使わないがブート時に設定を組み立てるため、
ダミー値を渡さないと Active Storage の初期化で落ちる。

```
docker build -t recipe_journey:dev .
docker run -d --name rj_test \
  --network recipe-journey_default \
  -e SECRET_KEY_BASE=$(openssl rand -hex 64) \
  -e DB_HOST=mysql -e DB_PASSWORD=password \
  -e R2_ENDPOINT=https://example.invalid -e R2_BUCKET=dummy \
  -e R2_ACCESS_KEY_ID=dummy -e R2_SECRET_ACCESS_KEY=dummy \
  -e R2_PUBLIC_HOST=https://img.example.invalid \
  -p 3300:80 recipe_journey:dev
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
- **GHCR への push が 403 になったら `kamal registry login`。** ビルドと push は
  リモートビルダー（debian の buildkit）から出るので、そちら側のログインが切れると
  private パッケージへの blob HEAD が 403 になる。Mac から手で push できてしまうので
  トークンの問題と紛らわしい。`kamal build push` だけで再現・確認できる
- **Chromium が macOS で起動しないことがある。** サンドボックス下だと
  `Failed to create socket directory` → ProcessSingleton の生成に失敗して自ら abort する。
  Mach サービス名の登録（`bootstrap_check_in`）と Unix ソケットの作成が塞がれているのが原因で、
  フラグでは回避できない。`bin/test-browser up` でコンテナのブラウザを使う
- **`driven_by` は `Capybara.register_driver` を上書きする。** Rails が `:cuprite` を
  自前で登録し直すので、ウィンドウサイズなどは `driven_by` の引数で渡さないと
  既定の 1400x1400 になる（`spec/support/capybara.rb`）
- **Chrome の DevTools は Host ヘッダが IP か localhost でないと弾く。** DNS リバインディング
  対策なので、compose のサービス名（`http://chrome:9222`）はそのままでは繋がらない。
  `spec/support/capybara.rb` の `TestBrowser.cdp_url` で IPv4 に解決してから渡している
- **devcontainer のイメージの Ruby は mise 管理**（`~/.local/share/mise/shims`）。
  Debian の `/etc/profile` が PATH を上書きするので、`ENV PATH` だけでなく
  `/etc/profile.d` にも shims を入れている

## デプロイ

`config/deploy.yml` の `TODO-` を埋めてから。

```
kamal setup      # 初回
kamal deploy
kamal migrate
```

構成は Cloudflare Tunnel → kamal-proxy(80) → app。ポートは1つも公開しない。
TLS は Cloudflare が終端するので `proxy.ssl` は false。

DB は accessory の MySQL（`kamal accessory boot mysql`）。同じサーバーに同居し、
ポートは公開せず Kamal のネットワーク内でだけ引く。データは accessory の
`directories: data:/var/lib/mysql` で永続化する。primary 以外の3スキーマ
（cache / queue / cable）は `config/mysql/init.sql` が初回に作る。

`.kamal/secrets` には `MYSQL_ROOT_PASSWORD` と、同じ値の `DB_PASSWORD` を置く。
