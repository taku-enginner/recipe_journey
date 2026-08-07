# R2 の公開配信はバケットに当てたカスタムドメイン経由で行う。
# Active Storage の S3 サービスは public: true のとき
# https://<bucket>.<endpoint host>/<key> を返すが、これは S3 API の
# エンドポイントで認証が必要なため公開アクセスできない。
# R2_PUBLIC_HOST が設定されているときだけ、その URL に差し替える。
#
# S3Service は遅延ロードされるので to_prepare では定数が未定義になる。
# Active Storage のロード後に実行する。
ActiveSupport.on_load(:active_storage_blob) do
  public_host = ENV["R2_PUBLIC_HOST"].presence
  next if public_host.nil?

  require "active_storage/service/s3_service"

  ActiveStorage::Service::S3Service.class_eval do
    define_method(:public_url) do |key, **|
      File.join(public_host, key)
    end
  end
end
