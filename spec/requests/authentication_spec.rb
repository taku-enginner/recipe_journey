require "rails_helper"

RSpec.describe "Authentication", type: :request do
  let(:password) { "password" }
  let!(:user) { User.create!(email_address: "taku@example.com", password: password) }

  describe "未認証のアクセス" do
    it "root は紹介ページで、アプリ本体はログイン画面にリダイレクトされる" do
      get root_path
      expect(response).to have_http_status(:ok)

      get recipe_books_path
      expect(response).to redirect_to(new_session_path)
    end
  end

  describe "ログイン" do
    it "正しい認証情報なら root に入れる" do
      post session_path, params: { email_address: user.email_address, password: password }
      expect(response).to redirect_to(root_path)

      follow_redirect!
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("今月")
    end

    it "誤ったパスワードならログイン画面に戻される" do
      post session_path, params: { email_address: user.email_address, password: "wrong" }

      expect(response).to redirect_to(new_session_path)
    end
  end

  describe "ログアウト" do
    it "ログアウトするとログイン画面に戻り、root に入れなくなる" do
      post session_path, params: { email_address: user.email_address, password: password }

      delete session_path
      expect(response).to redirect_to(new_session_path)

      # root は紹介ページに戻り、ログイン後のホームは出なくなる
      get root_path
      expect(response.body).not_to include("今月")
      expect(response.body).to include("旅をはじめる")
    end
  end
end
