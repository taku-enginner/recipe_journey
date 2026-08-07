require "capybara/cuprite"

# 実ブラウザ用のドライバ。Selenium は空きポート探索で外部 DNS を引くため
# sandbox 内で起動できないので、CDP で直接つなぐ Cuprite を使う。
#
# ブラウザは Playwright が入れた Chrome for Testing を借りる。
# 別の場所にある場合は CHROME_PATH で指定する。
CHROME_CANDIDATES = [
  ENV["CHROME_PATH"],
  Dir.glob(File.expand_path(
    "~/Library/Caches/ms-playwright/chromium-*/chrome-mac-arm64/Google Chrome for Testing.app/Contents/MacOS/Google Chrome for Testing"
  )).max,
  "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
].compact.freeze

Capybara.register_driver(:cuprite) do |app|
  Capybara::Cuprite::Driver.new(
    app,
    window_size: [ 390, 844 ], # iPhone 相当
    browser_path: CHROME_CANDIDATES.find { |path| File.executable?(path.to_s) },
    browser_options: { "no-sandbox": nil, "disable-dev-shm-usage": nil },
    process_timeout: 30,
    timeout: 15,
    headless: ENV["HEADED"].blank?
  )
end

RSpec.configure do |config|
  # 既定は rack_test。速く、JS を使わない縦断テストはこれで足りる。
  config.before(:each, type: :system) do
    driven_by :rack_test
  end

  # js: true を付けたものだけ実ブラウザで動かす。
  config.before(:each, type: :system, js: true) do
    driven_by :cuprite
  end
end
