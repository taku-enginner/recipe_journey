# Cloudflare Tunnel

ポート開放をせず（アウトバウンド接続のみ）、自宅 IP を隠し、TLS と DDoS 保護を
Cloudflare 側に任せる。Cloudflare Access を被せて Rails に到達する前に SSO で弾く。

## Quick Tunnel（ドメイン不要・検証用）

```
cloudflared tunnel --url http://localhost:3211
```

表示された `https://<random>.trycloudflare.com` を開いて到達を確認する。
URL は起動ごとに変わるので恒久利用はしない。

**このトンネルは認証なしで公開される。** 防壁が Rails のログインだけになるので、
確認が済んだらすぐ止める。

## Named Tunnel（本番）

```
cloudflared tunnel login
cloudflared tunnel create recipe-journey
cloudflared tunnel route dns recipe-journey recipe.example.com
```

`config.yml.example` を元に `config.yml` を作って:

```
cloudflared tunnel --config config/cloudflared/config.yml run
```

本番では systemd で常駐させる。稼働は 17〜22 時のみなので、サーバの起動・停止に
合わせてトンネルも上下する。稼働時間外は Cloudflare が 502 を返すため、
カスタムエラーページで「17時から開きます」と出す。

## Cloudflare Access

Zero Trust ダッシュボードで:

1. Access > Applications > Add an application > Self-hosted
2. ドメインを指定
3. Policy: Emails に自分のアドレスだけを許可
4. セッション期間を長め（1ヶ月）にする

他の人に使わせるときはこのポリシーを外す。
