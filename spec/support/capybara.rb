require "capybara/cuprite"
require "socket"
require "uri"

# 実ブラウザのドライバ。
#
# macOS では Chromium が Mach ポートの登録と Unix ソケットの作成を必要とするため、
# サンドボックス下だと ProcessSingleton の生成に失敗して起動できない。
# そこで Docker の headless-shell に CDP で繋ぐ形を既定にする（bin/test-browser up）。
# コンテナが無ければローカルの Chrome を起動する。
module TestBrowser
  CDP_URL = ENV.fetch("CHROME_URL", "http://127.0.0.1:9222")

  # ローカル起動時に借りるブラウザ。CHROME_PATH で上書きできる。
  LOCAL_CANDIDATES = [
    ENV["CHROME_PATH"],
    Dir.glob(File.expand_path(
      "~/Library/Caches/ms-playwright/chromium-*/chrome-mac-arm64/Google Chrome for Testing.app/Contents/MacOS/Google Chrome for Testing"
    )).max,
    "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
  ].compact.freeze

  # スマホ前提のアプリなので iPhone 相当で見る。
  VIEWPORT = [ 390, 844 ].freeze

  def self.remote?
    return @remote if defined?(@remote)

    uri = URI.parse(CDP_URL)
    @remote = Socket.tcp(uri.host, uri.port, connect_timeout: 0.5) { true }
  rescue StandardError
    @remote = false
  end

  # Chrome の DevTools は Host ヘッダが IP か localhost でないと弾くので、
  # compose のサービス名（chrome）は IPv4 に直してから渡す。
  def self.cdp_url
    uri = URI.parse(CDP_URL)
    uri.host = Addrinfo.getaddrinfo(uri.host, uri.port, Socket::AF_INET, :STREAM).first.ip_address
    uri.to_s
  rescue StandardError
    CDP_URL
  end

  def self.driver_options
    common = { process_timeout: 30, timeout: 15 }

    if remote?
      common.merge(url: cdp_url)
    else
      common.merge(
        browser_path: LOCAL_CANDIDATES.find { |path| File.executable?(path.to_s) },
        browser_options: { "no-sandbox": nil, "disable-dev-shm-usage": nil },
        headless: ENV["HEADED"].blank?
      )
    end
  end
end

if TestBrowser.remote?
  # コンテナの中のブラウザから届く必要があるので、Puma は全インターフェースで待ち受ける。
  # ただし Capybara.server_host は死活確認の宛先にも使われ、0.0.0.0 宛の HTTP は繋がらないので
  # 127.0.0.1 のままにして、バインド先だけ差し替える。
  Capybara.register_server :puma_all_interfaces do |app, port, _host, **options|
    Capybara.servers[:puma].call(app, port, "0.0.0.0", **options)
  end
  Capybara.server = :puma_all_interfaces

  Capybara.server_port = ENV.fetch("CAPYBARA_PORT", 3999).to_i
  Capybara.app_host = "http://#{ENV.fetch("CAPYBARA_HOST", "host.docker.internal")}:#{Capybara.server_port}"
end

RSpec.configure do |config|
  # 既定は rack_test。速く、JS を使わない縦断テストはこれで足りる。
  config.before(:each, type: :system) do
    driven_by :rack_test
  end

  # js: true を付けたものだけ実ブラウザで動かす。
  # driven_by は Capybara.register_driver(:cuprite) を上書きするので、
  # 設定はここから渡す（既定のままだと 1400x1400 になる）。
  config.before(:each, type: :system, js: true) do
    driven_by :cuprite, screen_size: TestBrowser::VIEWPORT, options: TestBrowser.driver_options
  end
end
