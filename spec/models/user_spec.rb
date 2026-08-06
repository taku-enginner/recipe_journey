require "rails_helper"

RSpec.describe User, type: :model do
  describe "メールアドレスの正規化" do
    it "前後の空白を落として小文字にする" do
      user = create(:user, email_address: "  Taku@Example.COM  ")

      expect(user.email_address).to eq("taku@example.com")
    end

    it "大文字違いは同一アドレス扱いになり重複登録できない" do
      create(:user, email_address: "taku@example.com")

      expect { create(:user, email_address: "TAKU@example.com") }
        .to raise_error(ActiveRecord::RecordNotUnique)
    end
  end
end
