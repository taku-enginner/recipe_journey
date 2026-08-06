RSpec.configure do |config|
  config.before(:each, type: :system) do
    # rack_test を使う。理由は2つ:
    #   1. sandbox 内では Selenium が空きポート探索で 8.8.8.8:53 に接続しようとして失敗する
    #   2. このアプリのコア体験（フォーム送信とページ遷移）に JS は不要
    # JS に依存する挙動（turbo_confirm の削除確認など）は対象外。
    # 実ブラウザで確かめたい場合は下の driven_by に差し替える:
    #   driven_by :selenium, using: :headless_chrome, screen_size: [ 390, 844 ]
    driven_by :rack_test
  end
end
