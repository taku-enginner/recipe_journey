require "rails_helper"

RSpec.describe "Registrations", type: :request do
  describe "登録画面" do
    it "未認証でも開ける" do
      get new_registration_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("旅をはじめる")
    end

    it "ログイン画面から辿れる" do
      get new_session_path

      expect(response.body).to include(new_registration_path)
      expect(response.body).to include("アカウントを作る")
    end
  end

  describe "登録" do
    it "作成してそのままログイン状態で root に入る" do
      expect {
        post registration_path, params: { user: { email_address: "  New@Example.COM  ", password: "password" } }
      }.to change(User, :count).by(1)

      expect(response).to redirect_to(root_path)
      expect(User.last.email_address).to eq("new@example.com")

      follow_redirect!
      expect(response).to have_http_status(:ok)
    end

    it "パスワードが8文字未満なら作らずに画面を出し直す" do
      expect {
        post registration_path, params: { user: { email_address: "short@example.com", password: "1234567" } }
      }.not_to change(User, :count)

      expect(response).to have_http_status(:unprocessable_content)
    end

    it "登録済みのメールアドレスは弾く（大文字違いも同じ扱い）" do
      create(:user, email_address: "taku@example.com")

      expect {
        post registration_path, params: { user: { email_address: "TAKU@example.com", password: "password" } }
      }.not_to change(User, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("すでに登録されています")
    end

    it "作られたアカウントでログインできる" do
      post registration_path, params: { user: { email_address: "new@example.com", password: "password" } }
      delete session_path

      post session_path, params: { email_address: "new@example.com", password: "password" }

      expect(response).to redirect_to(root_path)
    end
  end
end
