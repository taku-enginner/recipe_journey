# PWA アイコン（3a マス目）

```
public/icons/icon-180.png            apple-touch-icon
public/icons/icon-192.png
public/icons/icon-512.png
public/icons/icon-512-maskable.png   Android の丸/角丸マスク用（安全域 80%）
public/icons/icon-1024.png           ストア/予備
public/icons/icon.svg                ベクター原本
public/manifest.json
```

## <head> に入れるもの

```erb
<link rel="manifest" href="/manifest.json">
<link rel="apple-touch-icon" href="/icons/icon-180.png">
<meta name="theme-color" content="#3A3A2A">
<meta name="apple-mobile-web-app-capable" content="yes">
<meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">
<meta name="apple-mobile-web-app-title" content="レシピジャーニー">
```

iOS は角丸を自動でかけるので、PNG は角丸なしの正方形です。
色は 1b と同じ 墨 #3A3A2A / 卵黄 #E8A83A / トマト #C1462F / 未達 #5C5C46。
