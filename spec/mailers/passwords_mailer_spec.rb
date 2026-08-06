require "rails_helper"

RSpec.describe PasswordsMailer, type: :mailer do
  describe "#reset" do
    let(:user) { create(:user, email_address: "taku@example.com") }
    let(:mail) { described_class.reset(user) }

    it "日本語の件名で本人宛に送られる" do
      expect(mail.subject).to eq("【レシピジャーニー】パスワードの再設定")
      expect(mail.to).to eq([ "taku@example.com" ])
    end

    it "テキストパートに再設定リンクと有効期限が入る" do
      body = mail.text_part.decoded

      expect(body).to include("/passwords/")
      expect(body).to include("15 分で無効になります")
      expect(body).not_to include("translation missing")
    end

    it "HTML パートも日本語になっている" do
      body = mail.html_part.decoded

      expect(body).to include("こちらのページ")
      expect(body).not_to include("translation missing")
    end
  end
end
