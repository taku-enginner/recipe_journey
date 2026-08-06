email = ENV["SEED_USER_EMAIL"]
password = ENV["SEED_USER_PASSWORD"]

# 本番では ENV を明示したときだけ作る。デプロイ時の db:prepare で落ちないようにする。
if Rails.env.production? && (email.blank? || password.blank?)
  puts "SEED_USER_EMAIL / SEED_USER_PASSWORD が未設定なのでユーザー作成をスキップしました"
else
  email ||= "dev@example.com"
  password ||= "password"

  user = User.find_or_create_by!(email_address: email) { |u| u.password = password }
  puts "seeded user: #{user.email_address}"
end
